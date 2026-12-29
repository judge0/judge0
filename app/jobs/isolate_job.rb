require 'shellwords'
require 'tmpdir'

class IsolateJob < ApplicationJob
  retry_on RuntimeError, wait: 0.1.seconds, attempts: 100

  queue_as "#{ENV['JUDGE0_FLAVOR']}-default"

  STDIN_FILE_NAME = "stdin.txt"
  STDOUT_FILE_NAME = "stdout.txt"
  STDERR_FILE_NAME = "stderr.txt"
  METADATA_FILE_NAME = "metadata.txt"
  ADDITIONAL_FILES_ARCHIVE_FILE_NAME = "additional_files.zip"

  BOX_COUNT = 1000 # num_boxes in /usr/local/etc/isolate

  attr_reader :submission, :box_id, :boxdir,
              :source_file, :stdin_file, :stdout_file,
              :stderr_file, :metadata_file, :additional_files_archive_file

  def perform(submission_id)
    @submission = Submission.find(submission_id)
    submission.update(status: Status.process, started_at: DateTime.now, execution_host: ENV["HOSTNAME"])

    time = []
    memory = []

    submission.number_of_runs.times do
      with_sandbox do
        return if compile == :failure
        run
        verify
      end

      time << submission.time
      memory << submission.memory

      break if submission.status != Status.ac
    end

    submission.time = time.inject(&:+).to_f / time.size
    submission.memory = memory.inject(&:+).to_f / memory.size
    submission.save

  rescue StandardError => e
    raise unless submission
    submission.update(message: e.message, status: Status.boxerr, finished_at: DateTime.now)
  ensure
    call_callback if submission
  end

  private

  def with_sandbox
    @box_id = submission.id % BOX_COUNT
    # Hold the lock across all Isolate calls, including cleanup.
    File.open("/run/judge0/#{box_id}.lock", 'w') do |lock|
      lock.flock(File::LOCK_EX)
      root = IO.popen(['isolate', '--cg', '-b', box_id.to_s, '--init'], &:read).chomp
      raise "Cannot initialize sandbox #{box_id}" unless $?.success? && !root.empty?

      begin
        @boxdir = File.join(root, 'box')
        Dir.mktmpdir('submission') do |workdir|
          initialize_workdir(workdir)
          yield
        end
      ensure
        system('isolate', '--cg', '-b', box_id.to_s, '--cleanup', exception: true)
      end
    end
  end

  def initialize_workdir(workdir)
    @source_file = boxdir + "/" + submission.language.source_file.to_s
    @stdin_file = workdir + "/" + STDIN_FILE_NAME
    @stdout_file = workdir + "/" + STDOUT_FILE_NAME
    @stderr_file = workdir + "/" + STDERR_FILE_NAME
    @metadata_file = workdir + "/" + METADATA_FILE_NAME
    @additional_files_archive_file = boxdir + "/" + ADDITIONAL_FILES_ARCHIVE_FILE_NAME

    File.open(source_file, "wb") { |f| f.write(submission.source_code) } unless submission.is_project
    File.open(stdin_file, "wb") { |f| f.write(submission.stdin) }

    extract_archive
  end

  def isolate(command, cpu:, extra:, wall:, stack:, processes:, memory:, file_size:, options: [], **io)
    # Isolate now measures CPU time for the whole cgroup. For per-process
    # limits, let the kernel enforce the CPU budget and keep the wall timer.
    if submission.enable_per_process_and_thread_time_limit && cpu.positive?
      command = ['/usr/bin/prlimit', "--cpu=#{cpu.ceil}:#{(cpu + extra).ceil}", '--', *command]
      cpu = 0
    end
    args = ['isolate', '--cg', '-s', '-b', box_id, '-M', metadata_file,
            '-t', cpu.to_f, '-x', extra.to_f, '-w', wall.to_f, '-k', stack, "-p#{processes}",
            submission.enable_per_process_and_thread_memory_limit ? "-m#{memory}" : "--cg-mem=#{memory}",
            '-f', file_size, '-E', 'HOME=/tmp', '-E', 'PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin',
            '-E', 'LANG', '-E', 'LANGUAGE', '-E', 'LC_ALL', '-E', 'JUDGE0_HOMEPAGE', '-E', 'JUDGE0_SOURCE_CODE',
            '-E', 'JUDGE0_MAINTAINER', '-E', 'JUDGE0_VERSION', '-d', '/etc:noexec', '-d', '/nix/store',
            *options, '--run', '--', *command]
    FileUtils.rm_f(metadata_file)
    success = system(*args.map(&:to_s), **io)
    raise "Isolate failed in sandbox #{box_id}" unless File.size?(metadata_file) && $?.exitstatus != 2
    success
  end

  def extract_archive
    return unless submission.additional_files?

    File.open(additional_files_archive_file, "wb") { |f| f.write(submission.additional_files) }

    success = isolate(['/usr/bin/unzip', '-n', '-qq', ADDITIONAL_FILES_ARCHIVE_FILE_NAME],
                      cpu: 2, extra: 1, wall: 4, stack: Config::MAX_STACK_LIMIT,
                      processes: Config::MAX_MAX_PROCESSES_AND_OR_THREADS, memory: Config::MAX_MEMORY_LIMIT,
                      file_size: Config::MAX_EXTRACT_SIZE, in: File::NULL, out: File::NULL)
    raise 'Cannot extract additional files' unless success

    File.delete(additional_files_archive_file)
  end

  def command_for(phase, arguments)
    if submission.is_project
      script = ["#{phase}.sh", phase].find { |name| File.file?(File.join(boxdir, name)) }
      return if phase == 'compile' && !script
      command = ['/bin/bash', script || 'run']
    else
      path = submission.language["#{phase}_cmd"]
      return unless path
      command = [path]
    end
    command + Shellwords.split(arguments.to_s)
  end

  def compile
    command = command_for('compile', submission.compiler_options)
    return :success unless command

    success = isolate(command, cpu: Config::MAX_CPU_TIME_LIMIT, extra: 0, wall: Config::MAX_WALL_TIME_LIMIT,
                      stack: Config::MAX_STACK_LIMIT, processes: Config::MAX_MAX_PROCESSES_AND_OR_THREADS,
                      memory: Config::MAX_MEMORY_LIMIT, file_size: Config::MAX_MAX_FILE_SIZE,
                      options: ['--stderr-to-stdout'], in: File::NULL, out: stdout_file)
    submission.compile_output = File.size?(stdout_file) && File.binread(stdout_file)
    return :success if success

    if get_metadata[:status] == "TO"
      submission.compile_output = "Compilation time limit exceeded."
    end

    submission.finished_at = DateTime.now
    submission.time = nil
    submission.wall_time = nil
    submission.memory = nil
    submission.stdout = nil
    submission.stderr = nil
    submission.exit_code = nil
    submission.exit_signal = nil
    submission.message = nil
    submission.status = Status.ce
    submission.save

    return :failure
  end

  def run
    # Isolate 2.7 reports the peak for the lifetime of the cgroup. Start with
    # a fresh counter after extraction or compilation, keeping the box files.
    if File.exist?(metadata_file)
      group = "/sys/fs/cgroup/box-#{box_id}"
      system('sudo', 'rmdir', group, exception: true)
      system('sudo', 'mkdir', group, exception: true)
    end

    options = []
    options << '--stderr-to-stdout' if submission.redirect_stderr_to_stdout
    options << '--share-net' if submission.enable_network
    isolate(command_for('run', submission.command_line_arguments),
            cpu: submission.cpu_time_limit, extra: submission.cpu_extra_time, wall: submission.wall_time_limit,
            stack: submission.stack_limit, processes: submission.max_processes_and_or_threads,
            memory: submission.memory_limit, file_size: submission.max_file_size,
            options: options, in: stdin_file, out: stdout_file, err: stderr_file)
  end

  def verify
    submission.finished_at = DateTime.now

    metadata = get_metadata

    program_stdout = File.read(stdout_file)
    program_stdout = nil if program_stdout.empty?

    program_stderr = File.read(stderr_file)
    program_stderr = nil if program_stderr.empty?

    submission.time = metadata[:time]
    submission.wall_time = metadata[:"time-wall"]
    submission.memory = if submission.enable_per_process_and_thread_memory_limit
                          metadata[:"max-rss"]
                        else
                          metadata[:"cg-mem"] || metadata[:"max-rss"]
                        end
    submission.stdout = program_stdout
    submission.stderr = program_stderr
    submission.exit_code = metadata[:exitcode].try(:to_i) || 0
    submission.exit_signal = metadata[:exitsig].try(:to_i)
    submission.message = metadata[:message]
    submission.status = determine_status(metadata[:status], submission.exit_signal)

    submission.post_execution_filesystem = IO.popen(%w[/usr/bin/zip -y -q -r - .], chdir: boxdir, &:read)

    if submission.status == Status.boxerr &&
       (
         submission.message.to_s.match(/^execve\(.+\): Exec format error$/) ||
         submission.message.to_s.match(/^execve\(.+\): No such file or directory$/) ||
         submission.message.to_s.match(/^execve\(.+\): Permission denied$/)
       )
       submission.status = Status.exeerr
    end
  end

  def call_callback
    return unless submission.callback_url.present?

    serialized_submission = ActiveModelSerializers::SerializableResource.new(
      submission,
      {
        serializer: SubmissionSerializer,
        base64_encoded: true,
        fields: Fields::Submission.new("*").requested_fields
      }
    ).to_json

    Config::CALLBACKS_MAX_TRIES.times do
      begin
        response = HTTParty.put(
          submission.callback_url,
          body: serialized_submission,
          headers: {
            "Content-Type" => "application/json"
          },
          timeout: Config::CALLBACKS_TIMEOUT
        )
        break
      rescue Exception => e
      end
    end
  rescue Exception => e
  end

  def get_metadata
    metadata = File.read(metadata_file).split("\n").collect do |e|
      { e.split(":").first.to_sym => e.split(":")[1..-1].join(":") }
    end.reduce({}, :merge)
    return metadata
  end

  def determine_status(status, exit_signal)
    if status == "TO" || (submission.enable_per_process_and_thread_time_limit && exit_signal == Signal.list['XCPU'])
      return Status.tle
    elsif status == "SG"
      return Status.find_runtime_error_by_status_code(exit_signal)
    elsif status == "RE"
      return Status.nzec
    elsif status == "XX"
      return Status.boxerr
    elsif submission.expected_output.nil? || strip(submission.expected_output) == strip(submission.stdout)
      return Status.ac
    else
      return Status.wa
    end
  end

  def strip(text)
    return nil unless text
    text.split("\n").collect(&:rstrip).join("\n").rstrip
  rescue ArgumentError
    return text
  end
end

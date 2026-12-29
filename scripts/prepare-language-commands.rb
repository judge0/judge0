#!/usr/bin/env ruby
require 'json'

# The wrappers in all-8d0ebba ignore positional arguments. Keep the Nix store
# intact and replace only the links under /usr/local/share/judge0/languages.
root = '/usr/local/share/judge0/languages'
JSON.parse(File.read("#{root}/languages.json")).each do |language|
  id = language.fetch('id')
  next if language.fetch('is_archived') || id == 89

  directory = "#{root}/#{id}"
  profile = File.realpath(directory)
  File.unlink(directory)
  Dir.mkdir(directory)
  Dir.children(profile).each do |name|
    source = "#{profile}/#{name}"
    target = "#{directory}/#{name}"
    unless %w[compile run].include?(name)
      File.symlink(source, target)
      next
    end

    script = File.read(source).rstrip
    raise "Unknown wrapper: #{source}" unless script.include?('# Isolate command revision 2.')

    # .NET 7 and 8 reserve a 2 TiB memory file for the JIT. Use their
    # single-mapping mode inside Isolate to respect the file size limit.
    if [229, 230].include?(id)
      script.sub!('export HOME=', 'export DOTNET_EnableWriteXorExecute=0 HOME=')
    end

    # Link GNUstep against its Nix dependencies, including libgnutls. The
    # Ubuntu library installed with Ruby's build tools requires a newer glibc.
    if id == 79 && name == 'compile'
      library = script.match(/^base_libs=(.+)$/)[1] + '/libgnustep-base.so'
      dynamic = IO.popen(['readelf', '-d', library], &:read)
      paths = dynamic.match(/\((?:RUNPATH|RPATH)\).*?\[(.+)\]/)[1]
      script << " -Wl,-rpath-link,#{paths}"
    end

    # Insert arguments before a subsequent command or a positional source file.
    marker = if name == 'compile'
               case id
               when 45 then ' && ld '
               when 47 then ' && patchelf '
               when 60, 95, 106, 107 then ' main.go ||'
               when 209 then ' main.nim'
               end
             elsif id == 211
               ' --args "$args"'
             end
    if marker
      raise "Unexpected command: #{source}" unless script.sub!(marker) { ' "$@"' + marker }
    else
      script << ' "$@"'
    end
    # Replace the shell for direct executions so Isolate sees program signals.
    if name == 'run' && script.lines.last.start_with?('./main ', 'python3 ', 'python2 ', 'ruby ', 'node ', 'bash ')
      script.sub!(/^([^\n]+)\z/, 'exec \1')
    end
    File.write(target, script + "\n")
    File.chmod(0o755, target)
  end
end

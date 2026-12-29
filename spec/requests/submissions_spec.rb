require 'rails_helper'

RSpec.describe "Submissions", type: :request do
  before { Rails.application.load_seed }

  it 'accepts binary content and queues the saved submission' do
    program = File.binread(Rails.root.join('spec/fixtures/languages/44-a.out'))
    post '/submissions?base64_encoded=true', params: { language_id: 44, source_code: Base64.strict_encode64(program) }, as: :json

    expect(response).to have_http_status(:created)
    submission = Submission.find_by!(token: response.parsed_body.fetch('token'))
    expect(submission.source_code).to eq(program)
    expect(IsolateJob).to have_been_enqueued.with(submission.id)
  end

  it 'queues valid batch entries and returns an error for an archived ID' do
    entries = [72, 1, 307].map { |id| { language_id: id, source_code: 'puts RUBY_VERSION' } }
    expect do
      post '/submissions/batch?base64_encoded=false', params: { submissions: entries }, as: :json
    end.to have_enqueued_job(IsolateJob).twice

    expect(response).to have_http_status(:created)
    expect(response.parsed_body.map(&:keys)).to eq([['token'], ['language_id'], ['token']])
    expect(response.parsed_body[1]['language_id'].first).to include('archived')
  end
end

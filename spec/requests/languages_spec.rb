require 'rails_helper'

RSpec.describe "Languages", type: :request do
  it 'keeps the language of an existing submission when the catalog reloads' do
    Rails.application.load_seed
    submission = create(:submission, language_id: 72)
    Rails.application.load_seed

    expect(Language.count).to eq(128)
    expect(Language.unscoped.count).to eq(170)
    expect(Submission.find(submission.id).language.name).to eq('Ruby (2.7.0)')
  end

  it 'resolves a historical submission after its language becomes archived' do
    Rails.application.load_seed
    Language.unscoped.find(1).update!(is_archived: false)
    submission = create(:submission, language_id: 1)
    Rails.application.load_seed

    get "/submissions/#{submission.token}", params: { fields: 'language' }
    expect(response.parsed_body.fetch('language')).to include('id' => 1, 'name' => 'Bash (4.4)')
    expect(Language.exists?(1)).to be(false)
  end

  it 'rolls back a broken catalog update' do
    original = create(:language)
    path = '/usr/local/share/judge0/languages/languages.json'
    allow(File).to receive(:read).and_call_original
    allow(File).to receive(:read).with(path).and_return('[{"id":1,"is_archived":false}]')

    expect { Rails.application.load_seed }.to raise_error(ActiveRecord::RecordInvalid)
    expect(Language.find(original.id)).to eq(original)
  end

  describe "GET /languages" do
    it "has a 200 status code" do
      get languages_path
      expect(response).to have_http_status(200)
    end
  end
end

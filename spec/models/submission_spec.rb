require 'rails_helper'

RSpec.describe Submission, type: :model do
  it { should validate_presence_of(:source_code) }
  it { should validate_presence_of(:language_id) }

  describe "#language" do
    let(:language) { create(:language) }

    it "returns language" do
      submission = create(:submission, { language_id: language.id })
      expect(submission.language).to eq(language)
    end
  end

  it "is invalid because Language with given id doesn't exist" do
    submission = build(:submission, { language_id: Language.all.size + 1 })
    expect(submission).not_to be_valid
  end

  it "is valid because Language with given id exists" do
    language = create(:language)
    submission = build(:submission, { language_id: language.id })
    expect(submission).to be_valid
  end

  describe "Base64-backed fields" do
    it "returns the new value after reassignment" do
      submission = build(:submission)
      submission.stdout = "expected\n"
      expect(submission.stdout).to eq("expected\n")

      submission.stdout = "WRONG_OUTPUT\n"
      expect(submission.stdout).to eq("WRONG_OUTPUT\n")
    end

    it "returns the new value for every Base64-backed field" do
      submission = build(:submission)

      %i[source_code stdin stdout expected_output stderr compile_output].each do |field|
        submission.public_send("#{field}=", "first")
        expect(submission.public_send(field)).to eq("first")

        submission.public_send("#{field}=", "second")
        expect(submission.public_send(field)).to eq("second")
      end
    end
  end
end

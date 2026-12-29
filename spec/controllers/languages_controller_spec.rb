require 'rails_helper'

RSpec.describe LanguagesController, type: :controller do
  describe "GET #index" do
    it "returns all languages" do
      create_list(:language, 10)
      get :index
      json = JSON.parse(response.body)
      expect(response).to have_http_status(:ok)
      expect(json).to have_serialized(Language.all).with(LanguageSerializer, fields: [:id, :name])
    end
  end
end

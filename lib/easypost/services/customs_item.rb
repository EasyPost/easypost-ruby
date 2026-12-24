# frozen_string_literal: true

class EasyPost::Services::CustomsItem < EasyPost::Services::Service
  MODEL_CLASS = EasyPost::Models::CustomsItem # :nodoc:

  # Create a CustomsItem object
  def create(params)
    wrapped_params = { customs_item: params }
    response = @client.make_request(:post, 'customs_items', wrapped_params)

    EasyPost::InternalUtilities::Json.convert_json_to_object(response, MODEL_CLASS)
  end

  # Retrieve a CustomsItem object
  def retrieve(id)
    response = @client.make_request(:get, "customs_items/#{path_segment(id)}")

    EasyPost::InternalUtilities::Json.convert_json_to_object(response, MODEL_CLASS)
  end
end

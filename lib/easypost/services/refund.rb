# frozen_string_literal: true

class EasyPost::Services::Refund < EasyPost::Services::Service
  MODEL_CLASS = EasyPost::Models::Refund # :nodoc:

  # Create a Refund object
  def create(params = {})
    wrapped_params = { refund: params }
    response = @client.make_request(:post, 'refunds', wrapped_params)

    EasyPost::InternalUtilities::Json.convert_json_to_object(response, MODEL_CLASS)
  end

  # Retrieve a Refund object
  def retrieve(id)
    response = @client.make_request(:get, "refunds/#{path_segment(id)}")

    EasyPost::InternalUtilities::Json.convert_json_to_object(response, MODEL_CLASS)
  end

  # Retrieve all Refund objects
  def all(params = {})
    filters = { key: 'refunds' }.merge(params.slice(:start_datetime, :end_datetime))

    get_all_helper('refunds', MODEL_CLASS, params, filters)
  end

  # Get the next page of refunds
  def get_next_page(collection, page_size = nil)
    raise EasyPost::Errors::EndOfPaginationError.new unless more_pages?(collection)

    params = { before_id: collection.refunds.last.id }
    params[:page_size] = page_size unless page_size.nil?
    params.merge!(collection[EasyPost::InternalUtilities::Constants::FILTERS_KEY]).delete(:key)

    all(params)
  end
end

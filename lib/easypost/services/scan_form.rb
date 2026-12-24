# frozen_string_literal: true

class EasyPost::Services::ScanForm < EasyPost::Services::Service
  MODEL_CLASS = EasyPost::Models::ScanForm # :nodoc:

  # Create a ScanForm.
  def create(params = {})
    response = @client.make_request(:post, 'scan_forms', params)

    EasyPost::InternalUtilities::Json.convert_json_to_object(response, MODEL_CLASS)
  end

  # Retrieve a ScanForm.
  def retrieve(id)
    response = @client.make_request(:get, "scan_forms/#{path_segment(id)}")

    EasyPost::InternalUtilities::Json.convert_json_to_object(response, MODEL_CLASS)
  end

  # Retrieve a list of ScanForms
  def all(params = {})
    filters = { key: 'scan_forms' }.merge(params.slice(:start_datetime, :end_datetime))

    get_all_helper('scan_forms', MODEL_CLASS, params, filters)
  end

  # Get the next page of ScanForms.
  def get_next_page(collection, page_size = nil)
    raise EasyPost::Errors::EndOfPaginationError.new unless more_pages?(collection)

    params = { before_id: collection.scan_forms.last.id }
    params[:page_size] = page_size unless page_size.nil?
    params.merge!(collection[EasyPost::InternalUtilities::Constants::FILTERS_KEY]).delete(:key)

    all(params)
  end
end

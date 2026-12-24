# frozen_string_literal: true

require_relative '../internal_utilities'

# The base class for all services in the library.
class EasyPost::Services::Service
  def initialize(client)
    @client = client
  end

  protected

  # Encode a path parameter (usually an object ID) so it stays a single URL path segment.
  def path_segment(value)
    EasyPost::InternalUtilities.encode_path_segment(value)
  end

  def get_all_helper(endpoint, cls, params, filters = nil, beta = false)
    response = @client.make_request(
      :get, endpoint, params,
      beta ? 'beta' : EasyPost::InternalUtilities::Constants::API_VERSION,
    )

    response[EasyPost::InternalUtilities::Constants::FILTERS_KEY] = filters unless filters.nil?

    EasyPost::InternalUtilities::Json.convert_json_to_object(response, cls)
  end

  def more_pages?(collection)
    collection&.has_more
  end
end

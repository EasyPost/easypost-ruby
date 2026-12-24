# frozen_string_literal: true

require 'spec_helper'
require 'ostruct'

describe EasyPost::InternalUtilities do
  # Records each request line instead of sending the request, so tests see the URL that would go on the wire.
  let(:requests) { [] }
  let(:response_body) { '{"object": "Webhook", "id": "hook_123"}' }
  let(:client) do
    EasyPost::Client.new(
      api_key: 'EZTK_dummy',
      custom_client_exec: lambda { |method, uri, _headers, _open_timeout, _read_timeout, _body = nil|
        requests << "#{method.to_s.upcase} #{uri.request_uri}"
        OpenStruct.new(code: 200, body: response_body)
      },
    )
  end

  describe '.encode_path_segment' do
    it 'encodes every value as one segment' do
      expect(described_class.encode_path_segment('shp_123')).to eq('shp_123')
      expect(described_class.encode_path_segment('../api_keys')).to eq('..%2Fapi_keys')
      expect(described_class.encode_path_segment('a?b#c\\d%2e f')).to eq('a%3Fb%23c%5Cd%252e%20f')
      expect(described_class.encode_path_segment(123_456)).to eq('123456')
    end

    it 'rejects missing, empty and dot-segment values' do
      [nil, '', '.', '..'].each do |value|
        expect {
          described_class.encode_path_segment(value)
        }.to raise_error(EasyPost::Errors::InvalidParameterError)
      end
    end
  end

  it 'keeps a traversal id inside the intended collection' do
    client.webhook.delete('../api_keys/ak_123')
    client.webhook.retrieve('%2e%2e/api_keys/ak_123')
    client.webhook.retrieve('wh_1?x=1#frag')
    client.claim.cancel('../api_keys/ak_123')
    client.event.retrieve_payload('evt_1', '../../api_keys')

    expect(requests).to eq(
      [
        'DELETE /v2/webhooks/..%2Fapi_keys%2Fak_123',
        'GET /v2/webhooks/%252e%252e%2Fapi_keys%2Fak_123',
        'GET /v2/webhooks/wh_1%3Fx%3D1%23frag',
        'POST /v2/claims/..%2Fapi_keys%2Fak_123/cancel',
        'GET /v2/events/evt_1/payloads/..%2F..%2Fapi_keys',
      ],
    )
  end

  it 'keeps a traversal report type or id inside the reports collection' do
    client.report.create({ type: '../api_keys' })
    client.report.all({ type: '%2e%2e/api_keys' })
    client.report.retrieve('../api_keys/ak_123')

    expect(requests.map { |request| request.delete_suffix('?') }).to eq(
      [
        'POST /v2/reports/..%2Fapi_keys',
        'GET /v2/reports/%252e%252e%2Fapi_keys',
        'GET /v2/reports/..%2Fapi_keys%2Fak_123',
      ],
    )
  end

  it 'keeps a traversal FedEx account number inside the registrations collection' do
    account_number = '../api_keys/ak_123'
    client.fedex_registration.register_address(account_number)
    client.fedex_registration.request_pin(account_number, 'SMS')
    client.fedex_registration.validate_pin(account_number)
    client.fedex_registration.submit_invoice(account_number)

    expect(requests).to eq(
      [
        'POST /v2/fedex_registrations/..%2Fapi_keys%2Fak_123/address',
        'POST /v2/fedex_registrations/..%2Fapi_keys%2Fak_123/pin',
        'POST /v2/fedex_registrations/..%2Fapi_keys%2Fak_123/pin/validate',
        'POST /v2/fedex_registrations/..%2Fapi_keys%2Fak_123/invoice',
      ],
    )
  end

  describe 'with a traversal payment method id' do
    let(:response_body) do
      '{"id": "cust_123", "primary_payment_method": {"id": "../api_keys/ak_123", "object": "CreditCard"}}'
    end

    it 'keeps the id inside its collection' do
      client.billing.fund_wallet('100', 'primary')
      client.billing.delete_payment_method('primary')

      expect(requests).to eq(
        [
          'GET /v2/payment_methods',
          'POST /v2/credit_cards/..%2Fapi_keys%2Fak_123/charges',
          'GET /v2/payment_methods',
          'DELETE /v2/credit_cards/..%2Fapi_keys%2Fak_123',
        ],
      )
    end
  end

  it 'does not send a request for a missing or dot-segment id' do
    [nil, '', '.', '..'].each do |id|
      expect { client.webhook.delete(id) }.to raise_error(EasyPost::Errors::InvalidParameterError)
    end

    expect(requests).to be_empty
  end

  it 'rejects an unencoded empty or dot segment before any request' do
    [
      'webhooks/../api_keys',
      '/webhooks/./x',
      'webhooks/%2e%2E/x',
      'webhooks/.%2e/x',
      'webhooks\\..\\x',
      'webhooks//x',
      'webhooks/',
      '',
    ].each do |path|
      expect { client.make_api_call(:get, path) }.to raise_error(EasyPost::Errors::InvalidParameterError)
    end
    expect(requests).to be_empty

    client.make_api_call(:get, '/shipments/shp_123?next=/../x')
    expect(requests).to eq(['GET /v2/shipments/shp_123?next=/../x'])
  end
end

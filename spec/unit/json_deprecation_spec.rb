# Unless explicitly stated otherwise all files in this repository are licensed under the BSD-3-Clause License.
# This product includes software developed at Datadog (https://www.datadoghq.com/).
# Copyright 2011-Present Datadog, Inc.

require_relative '../spec_helper'
require 'open3'

describe 'JSON serialization' do
  it 'handles requests and responses without multi_json deprecation warnings' do
    script = <<-RUBY
      Warning[:deprecated] = true if defined?(Warning) && Warning.respond_to?(:[]=)
      require 'dogapi/common'
      service = Dogapi::APIService.new('api', 'app')
      request = service.prepare_request(Net::HTTP::Post, '/test', '', { 'answer' => 42 }, true, true)
      response = Struct.new(:code, :body, :content_type).new('200', '{"answer":42}', 'application/json')
      abort 'request body' unless request.body == '{"answer":42}'
      abort 'response body' unless service.handle_response(response) == ['200', { 'answer' => 42 }]
      old_service = Dogapi::Service.new('api')
      connection = Object.new
      connection.define_singleton_method(:request) { |req| response }
      old_service.define_singleton_method(:connect) { |&block| block.call(connection) }
      abort 'legacy response' unless old_service.request(Net::HTTP::Post, '/test', {}) == { 'answer' => 42 }
    RUBY
    _, stderr, status = Open3.capture3(Gem.ruby, '-Ilib', '-e', script)
    expect(status.success?).to be true
    expect(stderr).not_to match(/MultiJSON|MultiJson/)
  end
end

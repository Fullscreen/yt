require 'spec_helper'
require 'yt/models/url'

describe Yt::URL do
  subject(:url) { Yt::URL.new text }

  context 'given a YouTube playlist URL' do
    let(:text) { "https://www.youtube.com/playlist?list=#{id}" }

    describe 'works with existing playlists' do
      let(:id) { 'LLxO1tY8h1AhOz0T4ENwmpow' }
      it {expect(url.id).to eq id }
    end

    describe 'works with unknown playlists' do
      let(:id) { 'PL12--not-a-playlist' }
      it {expect(url.id).to eq id }
    end
  end

  context 'given a YouTube video URL' do
    let(:text) { "https://www.youtube.com/watch?v=#{id}" }

    describe 'works with existing videos' do
      let(:id) { 'gknzFj_0vvY' }
      it {expect(url.id).to eq id }
    end

    describe 'works with unknown videos' do
      let(:id) { 'abc123abc12' }
      it {expect(url.id).to eq id }
    end
  end

  context 'given a YouTube channel URL in the ID form' do
    let(:text) { "https://www.youtube.com/channel/#{id}" }

    describe 'works with existing channels' do
      let(:id) { 'UC4lU5YG9QDgs0X2jdnt7cdQ' }
      it {expect(url.id).to eq id }
    end

    describe 'works with unknown channels' do
      let(:id) { 'UC-not-an-actual-channel' }
      it {expect(url.id).to eq id }
    end
  end

  context 'given a YouTube channel URL in the handle form' do
    let(:text) { "https://www.youtube.com/@#{handle}/videos" }
    let(:id) { 'UC4lU5YG9QDgs0X2jdnt7cdQ' }
    let(:http) { double 'http' }
    let(:response) { Net::HTTPOK.new nil, nil, nil }

    before do
      allow(response).to receive(:body).and_return({items: [{id: id}]}.to_json)
      expect(Net::HTTP).to receive(:start).once { |*_args, &block| block.call http }
      expect(http).to receive(:request) do |request|
        expect(request.path).to include "forHandle=@#{encoded_handle}&"
        response
      end
    end

    describe 'works with a dot' do
      let(:handle) { 'some.one' }
      let(:encoded_handle) { 'some.one' }
      it {expect(url.id).to eq id }
    end

    describe 'works with percent-encoded characters' do
      let(:handle) { '%EC%9A%94%EB%A6%AC' }
      let(:encoded_handle) { '%EC%9A%94%EB%A6%AC' }
      it {expect(url.id).to eq id }
    end

    describe 'works with letters of any language' do
      let(:handle) { '요리' }
      let(:encoded_handle) { '%EC%9A%94%EB%A6%AC' }
      it {expect(url.id).to eq id }
    end
  end

  context 'given a YouTube channel URL in the custom form' do
    let(:text) { 'https://www.youtube.com/c/ogeeku' }

    let(:response) { Net::HTTPOK.new nil, nil, nil }

    before { allow(response).to receive(:body).and_return body }
    before { expect(Net::HTTP).to receive(:start).once.and_return response }

    describe 'ignores the IDs of other channels in the page' do
      let(:body) { '{"channelId":"UCxO1tY8h1AhOz0T4ENwmpow"}<link rel="canonical" href="https://www.youtube.com/channel/UC4lU5YG9QDgs0X2jdnt7cdQ">' }
      it {expect(url.id).to eq 'UC4lU5YG9QDgs0X2jdnt7cdQ' }
    end

    describe 'fails when the page is not of a channel' do
      let(:body) { '{"channelId":"UCxO1tY8h1AhOz0T4ENwmpow"}' }
      it {expect{url.id}.to raise_error Yt::Errors::NoItems }
    end
  end

  context 'given a YouTube channel URL in the custom form with percent-encoded characters' do
    let(:text) { 'https://www.youtube.com/c/caf%C3%A9/videos' }
    let(:http) { double 'http' }
    let(:response) { Net::HTTPOK.new nil, nil, nil }

    before do
      allow(response).to receive(:body).and_return '<link rel="canonical" href="https://www.youtube.com/channel/UC4lU5YG9QDgs0X2jdnt7cdQ">'
      expect(Net::HTTP).to receive(:start).once { |*_args, &block| block.call http }
      expect(http).to receive(:request) do |request|
        expect(request.path).to eq '/c/caf%C3%A9'
        response
      end
    end

    it {expect(url.id).to eq 'UC4lU5YG9QDgs0X2jdnt7cdQ' }
  end

  context 'given an existing YouTube channel' do
    let(:text) { 'youtube.com/channel/UCxO1tY8h1AhOz0T4ENwmpow' }
    it {expect(url.kind).to eq :channel }
  end

  context 'given an existing YouTube video' do
    let(:text) { 'youtube.com/watch?v=gknzFj_0vvY' }
    it {expect(url.kind).to eq :video }
  end

  context 'given an existing YouTube playlist' do
    let(:text) { 'youtube.com/playlist?list=LLxO1tY8h1AhOz0T4ENwmpow' }
    it {expect(url.kind).to eq :playlist }
  end

  context 'given an unknown YouTube channel URL' do
    let(:text) { 'youtube.com/channel/UC-too-short-to-be-an-id' }
    it {expect(url.kind).to eq :channel }
  end

  context 'given an unknown YouTube video URL' do
    let(:text) { 'youtu.be/not-an-id' }
    it {expect(url.kind).to eq :unknown }
  end

  context 'given an unknown text' do
    let(:text) { 'not-really-anything---' }
    it {expect(url.kind).to eq :unknown }
  end
end

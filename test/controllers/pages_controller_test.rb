require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "home page renders the charter" do
    get root_url

    assert_response :success
    assert_select "title", text: "Sure — your money is nobody's business"
    assert_select "h1 s", text: "training data"
    assert_select "h1", text: /business\./
    assert_select "a[href='https://app.sure.am/sessions/new']", text: "Try a demo"
    assert_select "a[href='https://github.com/we-promise/sure']", text: "Self-host it"
    assert_select ".charter-point", count: 3
    assert_select "a[href='#{brand_path}']"
  end

  test "brand page renders guidelines and asset downloads" do
    get brand_url

    assert_response :success
    assert_select "title", text: "Brand guidelines — Sure"
    assert_select "h1", text: "Brand guidelines"
    assert_select ".charter-section-title", count: 4
    assert_select "a[href='/brand/sure-brand-assets.zip']"
    assert_select "a[href='/brand/sure-brand.md']"
    %w[sure-am-wordmark-black sure-am-wordmark-white sure-symbol-color].each do |file|
      assert_select "a[href='/brand/#{file}.svg']"
      assert_select "a[href='/brand/#{file}.png']"
      assert File.exist?(Rails.public_path.join("brand", "#{file}.svg"))
      assert File.exist?(Rails.public_path.join("brand", "#{file}.png"))
    end
  end

  test "still shipping page renders the anniversary story" do
    travel_to Time.find_zone("America/Los_Angeles").local(2026, 7, 18, 12) do
      get still_shipping_url

      assert_response :success
      assert_select "title", text: "Still shipping — one year of Sure"
      assert_select "[data-controller='milestone-story']"
      assert_select "h1", text: /The last image/
      assert_select "[role='img'][aria-label='359 of 365 days carried forward']"
      assert_select "a[href='https://github.com/we-promise/sure']"
      assert_select "a[href='https://github.com/maybe-finance/maybe/releases/tag/v0.6.0']"
    end
  end

  test "still shipping page pluralizes a single remaining day" do
    travel_to Time.find_zone("America/Los_Angeles").local(2026, 7, 23, 12) do
      get still_shipping_url

      assert_response :success
      assert_select "span", text: "1 day to the anniversary"
    end
  end

  test "star count request uses short network timeouts" do
    response = mock
    response.expects(:is_a?).with(Net::HTTPSuccess).returns(true)
    response.expects(:body).returns('{"repo":{"stars":321}}')
    http = mock
    http.expects(:get).with("/repos/we-promise/sure").returns(response)
    Net::HTTP.expects(:start)
      .with("ungh.cc", 443, use_ssl: true, open_timeout: 2, read_timeout: 2)
      .yields(http)
      .returns(response)

    assert_equal 321, PagesController.new.send(:fetch_stars_count)
  end

  test "star count request ignores unsuccessful responses" do
    response = mock
    response.expects(:is_a?).with(Net::HTTPSuccess).returns(false)
    http = mock
    http.expects(:get).with("/repos/we-promise/sure").returns(response)
    Net::HTTP.expects(:start)
      .with("ungh.cc", 443, use_ssl: true, open_timeout: 2, read_timeout: 2)
      .yields(http)
      .returns(response)

    assert_nil PagesController.new.send(:fetch_stars_count)
  end
end

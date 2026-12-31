require "test_helper"

class ArticlesControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get articles_url
    assert_response :success
    assert_select "a[href='#{still_shipping_path}']", text: /last image wasn.t the last chapter/i
  end

  test "should get show" do
    get article_url(articles(:one))
    assert_response :success

    assert_select "script[type='application/ld+json']", count: 1 do |scripts|
      schema = JSON.parse(scripts.first.content)
      assert_equal "Article", schema["@type"]
      assert_equal articles(:one).title, schema["headline"]
    end
  end

  test "article structured data preserves special characters without allowing script breakout" do
    article = articles(:one)
    headline = "A \"quote\" & <tag> </script><script id='injected'>alert(1)</script>\u2028\u2029"
    article.update_columns(title: headline)

    get article_url(article)
    assert_response :success

    assert_select "script#injected", count: 0
    assert_select "script[type='application/ld+json']", count: 1 do |scripts|
      json = scripts.first.content
      assert_equal headline, JSON.parse(json)["headline"]
      assert_no_match(/[<>&\u2028\u2029]/, json)
    end
  end
end

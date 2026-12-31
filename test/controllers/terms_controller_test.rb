require "test_helper"

class TermsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @term = Term.create!(
      name: "Test Term",
      title: "Test Term Title",
      slug: "test-term",
      content: "This is the full content of the test term"
    )
  end

  test "should get index" do
    get terms_url
    assert_response :success
  end

  test "should get index with search query" do
    get terms_url, params: { q: "test" }
    assert_response :success
  end

  test "should get show for existing term" do
    get term_url(@term.slug)
    assert_response :success
  end

  test "should render valid and script-safe article JSON-LD" do
    headline = "Term \"quote\" & </script><script>alert(1)</script>\u2028\u2029"
    @term.update!(name: headline)

    schema = rendered_term_schema

    assert_equal "Article", schema["@type"]
    assert_equal headline, schema["headline"]
    assert_not schema.key?("@graph")
  end

  test "should render valid and script-safe graph JSON-LD" do
    description = "Video \"quote\" & </script><script>alert(1)</script>\u2028\u2029"
    @term.update!(
      video_id: "test-video",
      video_description: description,
      video_upload_date: Date.new(2026, 1, 1),
      video_duration: "PT1M3S"
    )

    schema = rendered_term_schema

    assert_equal "https://schema.org", schema["@context"]
    assert_equal [ "Article", "VideoObject" ], schema["@graph"].map { |entry| entry["@type"] }
    assert_equal @term.name, schema["@graph"].first["headline"]
    assert_equal description, schema["@graph"].last["description"]
  end

  test "should redirect to terms index when term not found" do
    get term_url("non-existent-term")
    assert_redirected_to terms_path
    assert_equal "The financial term you're looking for could not be found.", flash[:alert]
  end

  private

  def rendered_term_schema
    original_escape_setting = ActiveSupport.escape_html_entities_in_json
    ActiveSupport.escape_html_entities_in_json = false

    get term_url(@term.slug)
    assert_response :success

    schema = nil
    assert_select "script[type='application/ld+json']", count: 1 do |scripts|
      payload = scripts.first.text
      [ "<", ">", "&", "\u2028", "\u2029" ].each do |character|
        assert_not_includes payload, character
      end
      schema = JSON.parse(payload)
    end
    schema
  ensure
    ActiveSupport.escape_html_entities_in_json = original_escape_setting
  end
end

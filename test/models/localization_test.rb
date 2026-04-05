require "test_helper"

class LocalizationTest < ActiveSupport::TestCase
  test "uses en-NZ as the default locale" do
    assert_equal :"en-NZ", I18n.default_locale
    assert_includes I18n.available_locales, :"en-NZ"
  end

  test "formats long dates in New Zealand style" do
    formatted = I18n.l(Date.new(2026, 4, 5), format: :long, locale: :"en-NZ")

    assert_equal "5 April 2026", formatted
  end
end

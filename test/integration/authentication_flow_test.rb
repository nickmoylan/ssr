require "test_helper"

class AuthenticationFlowTest < ActionDispatch::IntegrationTest
  test "archived member cannot sign in" do
    post session_path, params: { email: members(:archived).email, password: "password123" }

    assert_response :unprocessable_entity
    assert_nil Current.member
  end

  test "archived member with an existing session is redirected to sign in" do
    sign_in_as members(:chair)
    members(:chair).update!(status: "archived")

    get dashboard_path

    assert_redirected_to new_session_path
  end
end

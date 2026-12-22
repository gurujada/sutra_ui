defmodule SutraUI.InputOTPTest do
  use ExUnit.Case, async: true
  import Phoenix.LiveViewTest
  import Phoenix.Component
  alias SutraUI.InputOTP

  describe "input_otp/1" do
    test "renders OTP input with slots" do
      assigns = %{}
      html = rendered_to_string(~H|<InputOTP.input_otp id="otp" name="code" length={6} />|)
      assert html =~ "input-otp"
      assert html =~ ~s(name="code")
      assert html =~ "data-otp-slot"
    end

    test "renders correct number of slots" do
      assigns = %{}
      html = rendered_to_string(~H|<InputOTP.input_otp id="otp" name="code" length={4} />|)
      # Count actual <input> elements that are visible slots
      assert length(Regex.scan(~r/<input[^>]*data-otp-slot/, html)) == 4
    end

    test "renders generated groups" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <InputOTP.input_otp id="otp" name="code" length={4} groups={[2, 2]}>
          <:separator>-</:separator>
        </InputOTP.input_otp>
        """)

      assert length(Regex.scan(~r/<input[^>]*data-otp-slot/, html)) == 4
      assert length(Regex.scan(~r/class="input-otp-group"/, html)) == 2
      assert html =~ "input-otp-separator"
    end

    test "renders hidden aggregate input" do
      assigns = %{}

      html =
        rendered_to_string(
          ~H|<InputOTP.input_otp id="otp" name="code" length={6} value="123456" />|
        )

      assert html =~ ~s(value="123456")
    end

    test "renders masked slots" do
      assigns = %{}
      html = rendered_to_string(~H|<InputOTP.input_otp id="otp" name="code" length={4} mask />|)
      assert html =~ ~s(type="password")
    end

    test "renders disabled state" do
      assigns = %{}

      html =
        rendered_to_string(~H|<InputOTP.input_otp id="otp" name="code" length={4} disabled />|)

      assert html =~ ~s(disabled)
    end

    test "renders invalid state" do
      assigns = %{}

      html =
        rendered_to_string(~H|<InputOTP.input_otp id="otp" name="code" length={4} invalid />|)

      assert html =~ ~s(data-invalid="true")
      assert html =~ ~s(aria-invalid="true")
    end
  end

  describe "input_otp/1 with a field, label, description and errors" do
    test "takes id, name, value and a used field's errors from the form" do
      form =
        to_form(%{"code" => "12"},
          as: :login,
          errors: [code: {"must have %{count} digits", count: 6}]
        )

      assigns = %{form: form}

      html =
        rendered_to_string(
          ~H|<InputOTP.input_otp field={@form[:code]} label="Code" description="By email" />|
        )

      assert html =~ ~s(name="login[code]" value="12")

      assert html =~
               ~s(<label id="login_code-label" for="login_code-0" class="label">Code</label>)

      assert html =~ ~s(id="login_code-description")
      assert html =~ "must have 6 digits"
      assert html =~ ~s(aria-labelledby="login_code-label")
      assert html =~ ~s(aria-describedby="login_code-description login_code-error")
      assert length(Regex.scan(~r/aria-invalid="true"/, html)) == 6
    end

    test "hides the errors of a field nobody used" do
      form =
        to_form(%{"code" => "", "_unused_code" => ""}, errors: [code: {"can't be blank", []}])

      assigns = %{form: form}
      html = rendered_to_string(~H|<InputOTP.input_otp field={@form[:code]} />|)

      refute html =~ "be blank"
      refute html =~ "aria-invalid"
    end

    test "is the slots alone without label, description or errors" do
      assigns = %{}
      html = rendered_to_string(~H|<InputOTP.input_otp id="otp" name="code" />|)
      refute html =~ "fieldset"
      refute html =~ ~s(aria-describedby)
    end

    test "needs an id and a name, or a field" do
      assigns = %{}

      assert_raise ArgumentError, ~r/`id` or a `field`/, fn ->
        rendered_to_string(~H|<InputOTP.input_otp name="code" />|)
      end
    end
  end
end

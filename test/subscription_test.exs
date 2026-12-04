defmodule RazorpayEx.SubscriptionTest do
  use ExUnit.Case, async: false
  import Mox

  alias RazorpayEx.{Plan, Subscription}

  setup :verify_on_exit!

  setup do
    Application.put_env(:razorpay_ex, :auth_type, :basic)
    Application.put_env(:razorpay_ex, :key_id, "test_key_id")
    Application.put_env(:razorpay_ex, :key_secret, "test_key_secret")
    :ok
  end

  defp ok(body, status \\ 200) do
    {:ok, %{status_code: status, body: body, headers: []}}
  end

  describe "Plan" do
    test "create posts to /plans" do
      expect(RazorpayEx.HttpClientMock, :request, fn :post, url, body, _h, _o ->
        assert url == "https://api.razorpay.com/v1/plans"
        assert Jason.decode!(body)["period"] == "monthly"
        ok(~s({"id":"plan_1","entity":"plan","period":"monthly","interval":1}))
      end)

      assert {:ok, plan} = Plan.create(%{period: "monthly", interval: 1})
      assert plan.id == "plan_1"
      assert plan.period == "monthly"
    end

    test "fetch encodes the id" do
      expect(RazorpayEx.HttpClientMock, :request, fn :get, url, _b, _h, _o ->
        assert url == "https://api.razorpay.com/v1/plans/plan_1%2Fx"
        ok(~s({"id":"plan_1/x","entity":"plan"}))
      end)

      assert {:ok, _} = Plan.fetch("plan_1/x")
    end

    test "fetch rejects an empty id" do
      assert {:error, %{code: "BAD_REQUEST"}} = Plan.fetch("")
    end

    test "all returns a list" do
      expect(RazorpayEx.HttpClientMock, :request, fn :get, url, _b, _h, _o ->
        assert url == "https://api.razorpay.com/v1/plans?count=2"

        ok(
          ~s({"entity":"collection","count":2,"items":[{"id":"plan_1","entity":"plan"},{"id":"plan_2","entity":"plan"}]})
        )
      end)

      assert {:ok, [%Plan{id: "plan_1"}, %Plan{id: "plan_2"}]} = Plan.all(%{count: 2})
    end
  end

  describe "Subscription" do
    test "create posts to /subscriptions and casts the entity" do
      expect(RazorpayEx.HttpClientMock, :request, fn :post, url, body, _h, _o ->
        assert url == "https://api.razorpay.com/v1/subscriptions"
        assert Jason.decode!(body)["plan_id"] == "plan_1"

        ok(
          ~s({"id":"sub_1","entity":"subscription","plan_id":"plan_1","status":"created","total_count":12})
        )
      end)

      assert {:ok, sub} = Subscription.create(%{plan_id: "plan_1", total_count: 12})
      assert sub.id == "sub_1"
      assert sub.status == "created"
      assert sub.total_count == 12
    end

    test "cancel posts to the cancel path with the params" do
      expect(RazorpayEx.HttpClientMock, :request, fn :post, url, body, _h, _o ->
        assert url == "https://api.razorpay.com/v1/subscriptions/sub_1/cancel"
        assert Jason.decode!(body)["cancel_at_cycle_end"] == true
        ok(~s({"id":"sub_1","entity":"subscription","status":"active"}))
      end)

      assert {:ok, sub} = Subscription.cancel("sub_1", %{cancel_at_cycle_end: true})
      assert sub.status == "active"
    end

    test "edit patches the subscription" do
      expect(RazorpayEx.HttpClientMock, :request, fn :patch, url, body, _h, _o ->
        assert url == "https://api.razorpay.com/v1/subscriptions/sub_1"
        assert Jason.decode!(body)["quantity"] == 2
        ok(~s({"id":"sub_1","entity":"subscription","quantity":2}))
      end)

      assert {:ok, sub} = Subscription.edit("sub_1", %{quantity: 2})
      assert sub.quantity == 2
    end

    test "pending_update reads the scheduled changes" do
      expect(RazorpayEx.HttpClientMock, :request, fn :get, url, _b, _h, _o ->
        assert url ==
                 "https://api.razorpay.com/v1/subscriptions/sub_1/retrieve_scheduled_changes"

        ok(~s({"id":"sub_1","entity":"subscription"}))
      end)

      assert {:ok, _} = Subscription.pending_update("sub_1")
    end

    test "cancel_scheduled_changes posts to its path" do
      expect(RazorpayEx.HttpClientMock, :request, fn :post, url, _b, _h, _o ->
        assert url ==
                 "https://api.razorpay.com/v1/subscriptions/sub_1/cancel_scheduled_changes"

        ok(~s({"id":"sub_1","entity":"subscription"}))
      end)

      assert {:ok, _} = Subscription.cancel_scheduled_changes("sub_1")
    end

    test "pause and resume post to their paths" do
      expect(RazorpayEx.HttpClientMock, :request, fn :post, url, body, _h, _o ->
        assert url == "https://api.razorpay.com/v1/subscriptions/sub_1/pause"
        assert Jason.decode!(body)["pause_at"] == "cycle_end"
        ok(~s({"id":"sub_1","entity":"subscription","status":"paused"}))
      end)

      assert {:ok, sub} = Subscription.pause("sub_1", %{pause_at: "cycle_end"})
      assert sub.status == "paused"

      expect(RazorpayEx.HttpClientMock, :request, fn :post, url, body, _h, _o ->
        assert url == "https://api.razorpay.com/v1/subscriptions/sub_1/resume"
        assert Jason.decode!(body)["resume_at"] == "now"
        ok(~s({"id":"sub_1","entity":"subscription","status":"active"}))
      end)

      assert {:ok, sub} = Subscription.resume("sub_1", %{resume_at: "now"})
      assert sub.status == "active"
    end

    test "delete_offer deletes the offer path" do
      expect(RazorpayEx.HttpClientMock, :request, fn :delete, url, _b, _h, _o ->
        assert url == "https://api.razorpay.com/v1/subscriptions/sub_1/offer_1"
        ok(~s({"id":"sub_1","entity":"subscription"}))
      end)

      assert {:ok, _} = Subscription.delete_offer("sub_1", "offer_1")
    end

    test "rejects an empty id on every call" do
      assert {:error, %{code: "BAD_REQUEST"}} = Subscription.fetch("")
      assert {:error, %{code: "BAD_REQUEST"}} = Subscription.cancel("")
      assert {:error, %{code: "BAD_REQUEST"}} = Subscription.edit("", %{})
      assert {:error, %{code: "BAD_REQUEST"}} = Subscription.pause("")
      assert {:error, %{code: "BAD_REQUEST"}} = Subscription.resume("")
      assert {:error, %{code: "BAD_REQUEST"}} = Subscription.delete_offer("", "offer_1")
    end

    test "all returns a list of subscriptions" do
      expect(RazorpayEx.HttpClientMock, :request, fn :get, url, _b, _h, _o ->
        assert url == "https://api.razorpay.com/v1/subscriptions?count=1"

        ok(
          ~s({"entity":"collection","count":1,"items":[{"id":"sub_1","entity":"subscription","status":"active"}]})
        )
      end)

      assert {:ok, [%Subscription{id: "sub_1", status: "active"}]} =
               Subscription.all(%{count: 1})
    end
  end
end

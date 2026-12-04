defmodule RazorpayEx.Subscription do
  @moduledoc """
  Subscription resource for the Razorpay API.

  A subscription charges a customer on a schedule, against a plan. It is the
  only part of the API that renews itself, so it is the only part where the
  webhook is the source of truth rather than a backstop: `subscription.charged`
  arrives whether or not the customer's browser was open.

  Ported from the Ruby SDK's `Razorpay::Subscription`.

  See: https://razorpay.com/docs/api/payments/subscriptions/
  """

  alias RazorpayEx.Client

  @type t :: %__MODULE__{
          id: String.t() | nil,
          entity: String.t() | nil,
          plan_id: String.t() | nil,
          customer_id: String.t() | nil,
          status: String.t() | nil,
          current_start: integer() | nil,
          current_end: integer() | nil,
          ended_at: integer() | nil,
          quantity: integer() | nil,
          notes: map() | nil,
          charge_at: integer() | nil,
          start_at: integer() | nil,
          end_at: integer() | nil,
          auth_attempts: integer() | nil,
          total_count: integer() | nil,
          paid_count: integer() | nil,
          customer_notify: boolean() | nil,
          created_at: integer() | nil,
          extra: map()
        }

  defstruct [
    :id,
    :entity,
    :plan_id,
    :customer_id,
    :status,
    :current_start,
    :current_end,
    :ended_at,
    :quantity,
    :notes,
    :charge_at,
    :start_at,
    :end_at,
    :auth_attempts,
    :total_count,
    :paid_count,
    :customer_notify,
    :created_at,
    extra: %{}
  ]

  @doc """
  Creates a subscription against a plan.

  ## Required Parameters

    - `plan_id`: the plan to charge against
    - `total_count`: how many charges the subscription is allowed to make

  ## Optional Parameters

    - `quantity`: units of the plan (default 1)
    - `customer_id`: an existing customer
    - `start_at`: unix timestamp for the first charge
    - `expire_by`: unix timestamp after which the subscription cannot start
    - `customer_notify`: whether Razorpay emails the customer (default true)
    - `addons`: extra one-off charges
    - `notes`: your own metadata

  ## Options

    - `:key_id`, `:key_secret`, `:access_token` - per-request credentials
    - `:retry` - transport retries. **Leave this at zero.** The Subscriptions
      API has no idempotency header, so a retried create makes a second
      subscription, and a second subscription charges the customer twice

  ## Examples

      {:ok, subscription} = RazorpayEx.Subscription.create(%{
        plan_id: "plan_9A33XWu170gUtm",
        total_count: 12,
        quantity: 1,
        customer_notify: true
      })
  """
  @spec create(map(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def create(params, opts \\ []) do
    Client.request(:post, "/subscriptions", params, opts)
  end

  @doc """
  Fetches a subscription by ID.

  ## Examples

      {:ok, subscription} = RazorpayEx.Subscription.fetch("sub_9A33XWu170gUtm")
  """
  @spec fetch(String.t(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def fetch(id, opts \\ [])

  def fetch(id, opts) when is_binary(id) and id != "" do
    Client.request(:get, "/subscriptions/#{URI.encode_www_form(id)}", %{}, opts)
  end

  def fetch(_id, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid subscription ID", 400)}

  @doc """
  Lists subscriptions.

  ## Examples

      {:ok, subscriptions} = RazorpayEx.Subscription.all(%{count: 10})
  """
  @spec all(map(), keyword()) :: {:ok, list(t())} | {:error, RazorpayEx.Error.t()}
  def all(params \\ %{}, opts \\ []) do
    Client.request(:get, "/subscriptions", %{}, Keyword.put(opts, :params, params))
  end

  @doc """
  Cancels a subscription.

  ## Parameters

    - `id`: subscription ID
    - `params`: `%{cancel_at_cycle_end: 1}` to let the current cycle finish, or
      `%{cancel_at_cycle_end: 0}` (or `%{}`) to cancel immediately

  ## `cancel_at_cycle_end` is an integer, not a boolean

  Razorpay's schema is `{"type": "integer", "enum": [0, 1]}`. Sending `true`
  is accepted and silently ignored: the call returns 200, the subscription stays
  `active`, and `has_scheduled_changes` stays `false`. Verified against test
  mode — `true` scheduled nothing, `0` cancelled immediately.

  ## Examples

      # Stop at the end of the paid cycle
      {:ok, subscription} =
        RazorpayEx.Subscription.cancel("sub_9A33XWu170gUtm", %{cancel_at_cycle_end: 1})

      # Stop now
      {:ok, subscription} = RazorpayEx.Subscription.cancel("sub_9A33XWu170gUtm")
  """
  @spec cancel(String.t(), map(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def cancel(id, params \\ %{}, opts \\ [])

  def cancel(id, params, opts) when is_binary(id) and id != "" do
    Client.request(:post, "/subscriptions/#{URI.encode_www_form(id)}/cancel", params, opts)
  end

  def cancel(_id, _params, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid subscription ID", 400)}

  @doc """
  Updates a subscription's plan, quantity, or remaining cycles.

  ## Examples

      {:ok, subscription} =
        RazorpayEx.Subscription.edit("sub_9A33XWu170gUtm", %{quantity: 2})
  """
  @spec edit(String.t(), map(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def edit(id, params, opts \\ [])

  def edit(id, params, opts) when is_binary(id) and id != "" do
    Client.request(:patch, "/subscriptions/#{URI.encode_www_form(id)}", params, opts)
  end

  def edit(_id, _params, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid subscription ID", 400)}

  @doc """
  Returns the changes scheduled for the next cycle, if any.

  ## Examples

      {:ok, pending} = RazorpayEx.Subscription.pending_update("sub_9A33XWu170gUtm")
  """
  @spec pending_update(String.t(), keyword()) :: {:ok, map()} | {:error, RazorpayEx.Error.t()}
  def pending_update(id, opts \\ [])

  def pending_update(id, opts) when is_binary(id) and id != "" do
    Client.request(
      :get,
      "/subscriptions/#{URI.encode_www_form(id)}/retrieve_scheduled_changes",
      %{},
      opts
    )
  end

  def pending_update(_id, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid subscription ID", 400)}

  @doc """
  Cancels the changes scheduled for the next cycle, leaving the subscription as
  it is.

  ## Examples

      {:ok, subscription} =
        RazorpayEx.Subscription.cancel_scheduled_changes("sub_9A33XWu170gUtm")
  """
  @spec cancel_scheduled_changes(String.t(), keyword()) ::
          {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def cancel_scheduled_changes(id, opts \\ [])

  def cancel_scheduled_changes(id, opts) when is_binary(id) and id != "" do
    Client.request(
      :post,
      "/subscriptions/#{URI.encode_www_form(id)}/cancel_scheduled_changes",
      %{},
      opts
    )
  end

  def cancel_scheduled_changes(_id, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid subscription ID", 400)}

  @doc """
  Pauses a subscription.

  ## Parameters

    - `id`: subscription ID
    - `params`: `%{pause_at: "now"}` or `%{pause_at: "cycle_end"}`

  ## Examples

      {:ok, subscription} =
        RazorpayEx.Subscription.pause("sub_9A33XWu170gUtm", %{pause_at: "cycle_end"})
  """
  @spec pause(String.t(), map(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def pause(id, params \\ %{}, opts \\ [])

  def pause(id, params, opts) when is_binary(id) and id != "" do
    Client.request(:post, "/subscriptions/#{URI.encode_www_form(id)}/pause", params, opts)
  end

  def pause(_id, _params, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid subscription ID", 400)}

  @doc """
  Resumes a paused subscription.

  ## Parameters

    - `id`: subscription ID
    - `params`: `%{resume_at: "now"}` or `%{resume_at: "cycle_end"}`

  ## Examples

      {:ok, subscription} =
        RazorpayEx.Subscription.resume("sub_9A33XWu170gUtm", %{resume_at: "now"})
  """
  @spec resume(String.t(), map(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def resume(id, params \\ %{}, opts \\ [])

  def resume(id, params, opts) when is_binary(id) and id != "" do
    Client.request(:post, "/subscriptions/#{URI.encode_www_form(id)}/resume", params, opts)
  end

  def resume(_id, _params, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid subscription ID", 400)}

  @doc """
  Removes an offer applied to a subscription.

  ## Examples

      {:ok, subscription} =
        RazorpayEx.Subscription.delete_offer("sub_9A33XWu170gUtm", "offer_9A33XWu170gUtm")
  """
  @spec delete_offer(String.t(), String.t(), keyword()) ::
          {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def delete_offer(id, offer_id, opts \\ [])

  def delete_offer(id, offer_id, opts) when is_binary(id) and id != "" and is_binary(offer_id) do
    Client.request(
      :delete,
      "/subscriptions/#{URI.encode_www_form(id)}/#{URI.encode_www_form(offer_id)}",
      %{},
      opts
    )
  end

  def delete_offer(_id, _offer_id, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid subscription or offer ID", 400)}
end

defmodule RazorpayEx.Plan do
  @moduledoc """
  Plan resource for the Razorpay API.

  A plan is the shape of a subscription: how much, how often, and for how many
  cycles. Create the plan once, then create a subscription against it.

  See: https://razorpay.com/docs/api/payments/subscriptions/
  """

  alias RazorpayEx.Client

  @type t :: %__MODULE__{
          id: String.t() | nil,
          entity: String.t() | nil,
          interval: integer() | nil,
          period: String.t() | nil,
          item: map() | nil,
          notes: map() | nil,
          created_at: integer() | nil,
          extra: map()
        }

  defstruct [
    :id,
    :entity,
    :interval,
    :period,
    :item,
    :notes,
    :created_at,
    extra: %{}
  ]

  @doc """
  Creates a plan.

  ## Parameters

    - `params`: Plan parameters

  ## Required Parameters

    - `period`: `"daily"`, `"weekly"`, `"monthly"` or `"yearly"`
    - `interval`: how many periods between charges (1 for monthly)
    - `item`: `%{name: "...", amount: 50000, currency: "INR", description: "..."}`

  ## Options

    - `:key_id`, `:key_secret`, `:access_token` - per-request credentials
    - `:retry` - transport retries. **Leave this at zero.** The Plans API has no
      idempotency header, so a retried create makes a second plan

  ## Examples

      {:ok, plan} = RazorpayEx.Plan.create(%{
        period: "monthly",
        interval: 1,
        item: %{name: "Patron", amount: 30000, currency: "INR"}
      })
  """
  @spec create(map(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def create(params, opts \\ []) do
    Client.request(:post, "/plans", params, opts)
  end

  @doc """
  Fetches a plan by ID.

  ## Examples

      {:ok, plan} = RazorpayEx.Plan.fetch("plan_9A33XWu170gUtm")
  """
  @spec fetch(String.t(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def fetch(id, opts \\ [])

  def fetch(id, opts) when is_binary(id) and id != "" do
    Client.request(:get, "/plans/#{URI.encode_www_form(id)}", %{}, opts)
  end

  def fetch(_id, _opts), do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid plan ID", 400)}

  @doc """
  Lists plans.

  ## Examples

      {:ok, plans} = RazorpayEx.Plan.all(%{count: 10})
  """
  @spec all(map(), keyword()) :: {:ok, list(t())} | {:error, RazorpayEx.Error.t()}
  def all(params \\ %{}, opts \\ []) do
    Client.request(:get, "/plans", %{}, Keyword.put(opts, :params, params))
  end
end

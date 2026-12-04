defmodule RazorpayEx.Payment do
  @moduledoc """
  Payment resource for Razorpay API.

  This module provides functions for working with payments:
  - Create, fetch, and list payments
  - Capture payments
  - Refund payments
  - Get payment details

  See: https://razorpay.com/docs/api/payments/
  """

  alias RazorpayEx.{Client, Idempotency}

  @type t :: %__MODULE__{
          id: String.t() | nil,
          entity: String.t() | nil,
          amount: integer() | nil,
          currency: String.t() | nil,
          status: String.t() | nil,
          order_id: String.t() | nil,
          invoice_id: String.t() | nil,
          international: boolean() | nil,
          method: String.t() | nil,
          amount_refunded: integer() | nil,
          refund_status: String.t() | nil,
          captured: boolean() | nil,
          description: String.t() | nil,
          card_id: String.t() | nil,
          bank: String.t() | nil,
          wallet: String.t() | nil,
          vpa: String.t() | nil,
          email: String.t() | nil,
          contact: String.t() | nil,
          notes: map() | nil,
          fee: integer() | nil,
          tax: integer() | nil,
          error_code: String.t() | nil,
          error_description: String.t() | nil,
          created_at: integer() | nil,
          extra: map()
        }

  defstruct [
    :id,
    :entity,
    :amount,
    :currency,
    :status,
    :order_id,
    :invoice_id,
    :international,
    :method,
    :amount_refunded,
    :refund_status,
    :captured,
    :description,
    :card_id,
    :bank,
    :wallet,
    :vpa,
    :email,
    :contact,
    :notes,
    :fee,
    :tax,
    :error_code,
    :error_description,
    :created_at,
    extra: %{}
  ]

  @doc """
  Fetches a payment by ID.

  ## Parameters

    - `id`: Payment ID

  ## Examples

      {:ok, payment} = RazorpayEx.Payment.fetch("pay_29QQoUBi66xm2f")
  """
  @spec fetch(String.t(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def fetch(id, opts \\ [])

  def fetch(id, opts) when is_binary(id) and id != "" do
    Client.request(:get, "/payments/#{URI.encode_www_form(id)}", %{}, opts)
  end

  def fetch(_id, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid payment ID", 400)}

  @doc """
  Lists all payments with optional filters.

  ## Parameters

    - `params`: Query parameters (count, skip, from, to, etc.)

  ## Examples

      # List first 10 payments
      {:ok, payments} = Razorpay.Payment.all(%{count: 10})

      # List payments from a specific date
      {:ok, payments} = RazorpayEx.Payment.all(%{from: 1633046400, to: 1633132800})
  """
  @spec all(map(), keyword()) :: {:ok, list(t())} | {:error, RazorpayEx.Error.t()}
  def all(params \\ %{}, opts \\ []) do
    Client.request(:get, "/payments", %{}, Keyword.put(opts, :params, params))
  end

  @doc """
  Captures a payment.

  ## Parameters

    - `id`: Payment ID
    - `amount`: Amount to capture (in paise)

  ## Options

    - `:idempotency_key` - sent as `X-Razorpay-Idempotency-Key`. Reuse the same
      key when retrying so a payment is never captured twice. With a key
      present, `retry:` is safe
    - `:retry` - number of transport retries

  ## Examples

      # Capture full amount
      {:ok, payment} = RazorpayEx.Payment.capture("pay_29QQoUBi66xm2f", 50000)

      # Capture partial amount
      {:ok, payment} = RazorpayEx.Payment.capture("pay_29QQoUBi66xm2f", 25000)

      # Safe to retry: the same key returns the same capture
      {:ok, payment} =
        RazorpayEx.Payment.capture("pay_29QQoUBi66xm2f", 50000,
          idempotency_key: "capture-9b2f1a", retry: 3
        )
  """
  @spec capture(String.t(), integer(), keyword()) ::
          {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def capture(id, amount, opts \\ [])

  def capture(id, amount, opts) when is_binary(id) and id != "" do
    Client.request(
      :post,
      "/payments/#{URI.encode_www_form(id)}/capture",
      %{amount: amount},
      Idempotency.opts(opts)
    )
  end

  def capture(_id, _amount, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid payment ID", 400)}

  @doc """
  Gets card details for a payment.

  ## Parameters

    - `id`: Payment ID

  ## Examples

      {:ok, card_details} = RazorpayEx.Payment.card("pay_29QQoUBi66xm2f")
  """
  @spec card(String.t(), keyword()) :: {:ok, map()} | {:error, RazorpayEx.Error.t()}
  def card(id, opts \\ [])

  def card(id, opts) when is_binary(id) and id != "" do
    Client.request(:get, "/payments/#{URI.encode_www_form(id)}/card", %{}, opts)
  end

  def card(_id, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid payment ID", 400)}

  @doc """
  Gets bank transfer details for a payment.

  ## Parameters

    - `id`: Payment ID

  ## Examples

      {:ok, bank_transfer} = RazorpayEx.Payment.bank_transfer("pay_29QQoUBi66xm2f")
  """
  @spec bank_transfer(String.t(), keyword()) :: {:ok, map()} | {:error, RazorpayEx.Error.t()}
  def bank_transfer(id, opts \\ [])

  def bank_transfer(id, opts) when is_binary(id) and id != "" do
    Client.request(:get, "/payments/#{URI.encode_www_form(id)}/bank_transfer", %{}, opts)
  end

  def bank_transfer(_id, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid payment ID", 400)}

  @doc """
  Refreshes payment status.

  ## Parameters

    - `id`: Payment ID

  ## Examples

      {:ok, payment} = RazorpayEx.Payment.refresh("pay_29QQoUBi66xm2f")
  """
  @spec refresh(String.t(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def refresh(id, opts \\ [])

  def refresh(id, opts) when is_binary(id) and id != "" do
    Client.request(:post, "/payments/#{URI.encode_www_form(id)}/refresh", %{}, opts)
  end

  def refresh(_id, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid payment ID", 400)}

  @doc """
  Updates payment details.

  ## Parameters

    - `id`: Payment ID
    - `params`: Update parameters (notes, etc.)

  ## Examples

      {:ok, payment} = Razorpay.Payment.update("pay_29QQoUBi66xm2f", %{
        notes: %{updated_reason: "Customer requested update"}
      })
  """
  @spec update(String.t(), map(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def update(id, params, opts \\ [])

  def update(id, params, opts) when is_binary(id) and id != "" do
    Client.request(:patch, "/payments/#{URI.encode_www_form(id)}", params, opts)
  end

  def update(_id, _params, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid payment ID", 400)}
end

defmodule RazorpayEx.Customer do
  @moduledoc """
  Customer resource for Razorpay API.

  This module provides functions for working with customers:
  - Create, fetch, update, and list customers
  - Manage customer details and tokens

  See: https://razorpay.com/docs/api/customers/
  """

  alias RazorpayEx.Client

  @type t :: %__MODULE__{
          id: String.t() | nil,
          entity: String.t() | nil,
          name: String.t() | nil,
          email: String.t() | nil,
          contact: String.t() | nil,
          gstin: String.t() | nil,
          notes: map() | nil,
          created_at: integer() | nil,
          extra: map()
        }

  defstruct [
    :id,
    :entity,
    :name,
    :email,
    :contact,
    :gstin,
    :notes,
    :created_at,
    extra: %{}
  ]

  @doc """
  Creates a new customer.

  ## Parameters

    - `params`: Customer parameters (name, email, contact, etc.)

  ## Required Parameters

    - `name`: Customer name
    - `email`: Customer email
    - `contact`: Customer contact number

  ## Optional Parameters

    - `gstin`: Customer GSTIN
    - `notes`: Additional notes

  ## Examples

      {:ok, customer} = RazorpayEx.Customer.create(%{
        name: "John Doe",
        email: "john@example.com",
        contact: "+919999999999",
        notes: %{
          customer_since: "2023"
        }
      })
  """
  @spec create(map(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def create(params, opts \\ []) do
    Client.request(:post, "/customers", params, opts)
  end

  @doc """
  Fetches a customer by ID.

  ## Parameters

    - `id`: Customer ID

  ## Options

    - `:key_id`, `:key_secret`, `:access_token` - per-request credentials, for a
      multi-tenant application that serves several merchants

  ## Examples

      {:ok, customer} = RazorpayEx.Customer.fetch("cust_9A33XWu170gUtm")
  """
  @spec fetch(String.t(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def fetch(id, opts \\ [])

  def fetch(id, opts) when is_binary(id) and id != "" do
    Client.request(:get, "/customers/#{URI.encode_www_form(id)}", %{}, opts)
  end

  def fetch(_id, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid customer ID", 400)}

  @doc """
  Updates a customer.

  ## Parameters

    - `id`: Customer ID
    - `params`: Update parameters (name, email, contact, notes, etc.)

  ## Examples

      {:ok, customer} = Razorpay.Customer.update("cust_9A33XWu170gUtm", %{
        name: "John Updated",
        email: "updated@example.com",
        notes: %{updated_at: "2024-01-01"}
      })
  """
  @spec update(String.t(), map(), keyword()) :: {:ok, t()} | {:error, RazorpayEx.Error.t()}
  def update(id, params, opts \\ [])

  def update(id, params, opts) when is_binary(id) and id != "" do
    Client.request(:put, "/customers/#{URI.encode_www_form(id)}", params, opts)
  end

  def update(_id, _params, _opts),
    do: {:error, RazorpayEx.Error.new(:bad_request, "Invalid customer ID", 400)}

  @doc """
  Lists all customers with optional filters.

  ## Parameters

    - `params`: Query parameters (count, skip, etc.)

  ## Examples

      # List first 10 customers
      {:ok, customers} = RazorpayEx.Customer.all(%{count: 10})
  """
  @spec all(map(), keyword()) :: {:ok, list(t())} | {:error, RazorpayEx.Error.t()}
  def all(params \\ %{}, opts \\ []) do
    Client.request(:get, "/customers", %{}, Keyword.put(opts, :params, params))
  end
end

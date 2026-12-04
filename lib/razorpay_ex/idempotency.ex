defmodule RazorpayEx.Idempotency do
  @moduledoc false

  # Razorpay accepts an idempotency key on its create endpoints and returns the
  # original response when the same key is sent again. Refunds use their own
  # header (`X-Refund-Idempotency`); everything else uses
  # `X-Razorpay-Idempotency-Key`.
  #
  # The key must be at least 10 characters. Razorpay does not enforce a format
  # beyond that, but a UUID is the obvious choice.

  @default_header "X-Razorpay-Idempotency-Key"

  @doc """
  Moves `:idempotency_key` out of the options and into a request header.
  """
  @spec opts(keyword(), String.t()) :: keyword()
  def opts(opts, header \\ @default_header) do
    case Keyword.pop(opts, :idempotency_key) do
      {nil, opts} ->
        opts

      {key, opts} ->
        header = {header, to_string(key)}
        existing = Keyword.get(opts, :headers, [])
        Keyword.put(opts, :headers, [header | List.wrap(existing)])
    end
  end
end

output_buffer.safe_concat(<<~TEXT)
  Welcome #{@email}!

  You can confirm your account email using this link:
  #{confirmation_url(@resource, confirmation_token: @token)}
TEXT

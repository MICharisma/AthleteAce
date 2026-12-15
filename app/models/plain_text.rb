module PlainText
  HIDDEN = /[\u200B\u202A-\u202E\u2060\u2066-\u2069\uFEFF]/

  NORMALIZER = ->(value) { value.gsub(HIDDEN, "") }
end

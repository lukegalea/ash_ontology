import Config

# Ash 3.40 requires a string-length counting rule; the overlay's strings are
# names and labels, so codepoints (the recommended, SQL-consistent count).
config :ash, default_string_length_count: :codepoints

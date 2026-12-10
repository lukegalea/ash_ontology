import Config

# The model-map tests read the committed fixture overlay through the same
# paths the reader uses; the config entry is the first place it looks.
config :ash_ontology, :overlay_path, "test/support/fixtures/ontology.json"

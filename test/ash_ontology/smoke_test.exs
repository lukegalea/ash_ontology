defmodule AshOntology.SmokeTest do
  use ExUnit.Case, async: true

  test "the package compiles and names its format" do
    assert AshOntology.Document.format() == "ash_ontology/1"
  end
end

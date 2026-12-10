# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Source do
  @moduledoc """
  The behaviour a host implements to feed the overlay generator.

  The generator reads everything about a build through its source: which
  resources are inventoried, what the semantic manifest says about them, and —
  only for backing kinds no package declares — the host's own backing shapes.
  A source has one caller per callback in the adopting host; the callbacks
  exist because exactly one host concept answers each.

  ## Example

      defmodule MyApp.OntologySource do
        @behaviour AshOntology.Source

        @impl true
        def otp_app, do: :my_app

        @impl true
        def resources, do: MyApp.DataInventory.resources()

        @impl true
        def manifest, do: AshAgentTools.semantic_manifest(:my_app)

        @impl true
        def backing(_resource), do: nil

        @impl true
        def packs_dir, do: nil

        @impl true
        def sections, do: %{}
      end

  Set `config :ash_ontology, source: MyApp.OntologySource` and run
  `mix ash_ontology.overlay`.
  """

  @typedoc """
  One hop of a host backing's chain: the same shape the overlay's `hops[]`
  carries. `kind` and `resource` are required; `relation`, `attributes` and
  `phase` are optional and omitted when nil or absent.
  """
  @type hop :: %{
          required(:kind) => String.t(),
          required(:resource) => String.t(),
          optional(:relation) => map() | nil,
          optional(:attributes) => [String.t()] | nil,
          optional(:phase) => String.t() | nil
        }

  @typedoc "A host-declared backing: its kind and its hop chain."
  @type backing :: {:host, String.t(), [hop()]}

  @doc "The app whose manifest and priv dir are read."
  @callback otp_app() :: atom()

  @doc "The inventoried resources."
  @callback resources() :: [module()]

  @doc "The semantic manifest document."
  @callback manifest() :: map()

  @doc """
  The host's backing of `resource`, for kinds no package declares:
  `{:host, kind, hops}` or `nil`. Called only when no package kind matches.
  """
  @callback backing(module()) :: backing() | nil

  @doc """
  The directory of recipe packs, for the actions' `bpmn` and `recipes` edges;
  `nil` when the host has none.
  """
  @callback packs_dir() :: Path.t() | nil

  @doc """
  Section-map rows for the host's own extensions: `inspect(extension) <>
  "." <> section_name` to where the overlay carries that section's
  information, or why it does not. Merged under the package's map.
  """
  @callback sections() :: %{String.t() => String.t()}
end

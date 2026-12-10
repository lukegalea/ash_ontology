# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Type do
  @moduledoc """
  One type of the build, as the model map shows it: what it is, where its rows
  come from, and what its actions do.

  A row per inventoried resource, read from the generated overlay
  (`docs/ontology.json`) — never computed live and never stored. The table
  shows the type with its backing facet, its declared relation and its hop
  chain (a façade's chain walks down to what its source itself reads); the
  actions, hops and estate sections are reports over the same overlay plus
  `ash_strangler`'s column lineage.

  The overlay describes the code, so this resource holds no deployment data
  and nothing about the reader: the read is authorized for anyone who can open
  the surface; the host's door decides who opens the surface.
  """

  use Ash.Resource, domain: AshOntology.Domain, data_layer: Ash.DataLayer.Simple

  attributes do
    attribute :id, :string, primary_key?: true, allow_nil?: false, public?: true
    attribute :module, :string, allow_nil?: false, public?: true
    attribute :domain, :string, allow_nil?: false, public?: true
    attribute :kind, :string, allow_nil?: false, public?: true
    attribute :phase, :string, public?: true
    attribute :rows_from, :string, allow_nil?: false, public?: true
    attribute :hops, :string, public?: true
    attribute :actions, :integer, allow_nil?: false, public?: true
    attribute :relationship_count, :integer, allow_nil?: false, public?: true
  end

  actions do
    read :read do
      primary? true
      prepare AshOntology.Preparations.Types
    end

    action :actions, {:array, :map} do
      description "Every action of every type, with its effects, posture and lineage edges."

      argument :resource, :string do
        description "A whole or partial module name; absent means every type."
      end

      run AshOntology.Actions
    end

    action :hops, {:array, :map} do
      description "Every hop of every hop chain, in the chain's order."

      run AshOntology.Hops
    end

    action :estate, {:array, :map} do
      description "What each strangled mapping covers of its legacy relation, column by column."

      argument :resource, :string do
        description "A whole or partial module name; absent means every strangled type."
      end

      run AshOntology.Estate
    end
  end

  @doc "The table's rows, one per overlay entry."
  @spec rows() :: [t()]
  def rows do
    AshOntology.Overlay.resources()
    |> Enum.map(fn entry ->
      struct!(
        __MODULE__,
        %{
          id: entry.module,
          module: entry.module,
          domain: entry.domain,
          kind: entry.kind,
          phase: entry.phase && ":#{entry.phase}",
          rows_from: AshOntology.Overlay.relation_string(entry.relation),
          hops: AshOntology.Overlay.hops_string(entry.hops),
          actions: length(entry.actions),
          relationship_count: length(entry.relationships)
        }
      )
    end)
  end
end

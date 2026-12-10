# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.UI do
  @moduledoc """
  The model map as an A2UI surface, `surface_id "ontology"`.

    * **Types.** One row per inventoried resource: its backing facet (`kind`,
      `phase`), the relation its rows come from, its hop chain — a façade's
      chain walks down to what its source itself reads — and its action and
      relationship counts.
    * **The chains.** A diagram of every type whose rows come from somewhere
      else, each hop's kind on its edge. An `owned` type draws nothing: its row
      source is the relation its own row names.
    * **Actions.** Every action with its declared effects, approval posture,
      consequence and lineage edges — what runs it (an Oban trigger, a process
      a pack starts, a recipe) and what it signals.
    * **Hops.** Every hop of every chain, in order.
    * **Estate.** For each strangled type, how much of the legacy relation the
      mapping covers and what each column feeds.

  Everything is read from the generated overlay and `ash_strangler`'s
  declarations of this build; no action reads a row of the application, and the
  read runs as whoever opened the surface, without a tenant. Read-only: nothing
  here is offered as a write, because a map of the code is not a surface over
  the data. The host's door decides who opens the surface.
  """

  use AshA2ui.Standalone

  a2ui do
    for_resource(AshOntology.Type)
    surface_id("ontology")
    title("Model map")
    record_label("type")

    query :default do
      search_fields([:module, :domain])
      sortable([:module, :kind, :domain])
      filters([:kind])
      default_sort module: :asc
      page_size(25)
      max_page_size 250

      empty_state(
        title: "The overlay is empty",
        message:
          "No resource is inventoried. Run `mix ash_ontology.overlay` " <>
            "and commit what it writes."
      )
    end

    component :table do
      fields [:module, :domain, :kind, :phase, :rows_from, :hops, :actions, :relationship_count]
      read_action :read
      query(:default)

      row_layout do
        title(:module)
        badge(:kind)
        meta([:domain, :phase, :rows_from, :hops, :actions, :relationship_count])
        columns(3)
      end
    end

    diagram :chains do
      label("Where rows come from")

      description "Every type whose rows come from somewhere else, one hop per edge. " <>
                    "A façade's chain walks down to the table its source reads; a strangled " <>
                    "type's walks down to its legacy relation."

      source AshOntology.Diagram
    end

    component :report, :actions do
      action :actions
      params([:resource])

      fields [
        :resource,
        :action,
        :action_type,
        :primary,
        :consequence,
        :posture,
        :effects,
        :edges
      ]
    end

    component :report, :hops do
      action :hops
      fields [:resource, :position, :kind, :source, :relation]
    end

    component :report, :estate do
      action :estate
      params([:resource])
      fields [:resource, :phase, :column, :type, :maps_to, :classification]
    end

    field :module do
      label("Type")
    end

    field :domain do
      label("Domain")
    end

    field :kind do
      label("Backing facet")
    end

    field :phase do
      label("Strangler phase")
    end

    field :rows_from do
      label("Rows come from")
    end

    field :hops do
      label("Hop chain")
    end

    field :actions do
      label("Actions")
    end

    field :relationship_count do
      label("Relationships")
    end

    field :resource do
      label("Type")
    end

    field :action do
      label("Action")
    end

    field :action_type do
      label("Action type")
    end

    field :primary do
      label("Primary")
    end

    field :consequence do
      label("Consequence")
    end

    field :posture do
      label("Approval posture")
    end

    field :effects do
      label("Effects")
    end

    field :edges do
      label("Lineage edges")
    end

    field :position do
      label("Hop")
    end

    field :source do
      label("Source")
    end

    field :relation do
      label("Relation")
    end

    field :column do
      label("Legacy column")
    end

    field :type do
      label("Column type")
    end

    field :maps_to do
      label("Feeds")
    end

    field :classification do
      label("Classification")
    end
  end
end

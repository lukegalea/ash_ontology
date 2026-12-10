# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Hops do
  @moduledoc """
  The hops report's rows: one per hop of every hop chain, in the chain's order.
  A façade's chain walks down through its row source to what that source itself
  reads, so the table shows the whole walk from the type's vocabulary to the
  relation its rows finally come from.
  """

  use Ash.Resource.Actions.Implementation

  alias AshOntology.Overlay

  @impl true
  def run(_input, _opts, _context) do
    rows =
      Overlay.resources()
      |> Enum.flat_map(fn entry ->
        entry.hops
        |> Enum.with_index(1)
        |> Enum.map(fn {hop, position} ->
          %{
            resource: entry.module,
            position: position,
            kind: hop["kind"],
            source: hop["source"],
            relation: Overlay.relation_string(hop["relation"])
          }
        end)
      end)
      |> Enum.sort_by(&{&1.resource, &1.position})

    {:ok, rows}
  end
end

# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Estate do
  @moduledoc """
  The estate report's rows: for each strangled type, how much of its legacy
  relation the mapping covers and what each column feeds, read from
  `ash_strangler` (the twin's columns, the constructed lineage's edges).

  The first row of each type is its coverage line; the rows under it are the
  relation's columns, sorted by name, each with what it feeds and how the value
  travels.
  """

  use Ash.Resource.Actions.Implementation

  alias AshOntology.Overlay

  @impl true
  def run(input, _opts, _context) do
    filter = Ash.ActionInput.get_argument(input, :resource)

    rows =
      Overlay.estates()
      |> Enum.filter(&matches?(&1.resource, filter))
      |> Enum.flat_map(fn estate ->
        header = %{
          resource: estate.resource,
          phase: estate.phase,
          column: "",
          type: "",
          maps_to: estate.coverage,
          classification: ""
        }

        column_rows =
          Enum.map(estate.columns, fn column ->
            Map.merge(%{resource: estate.resource, phase: estate.phase}, column)
          end)

        [header | column_rows]
      end)

    {:ok, rows}
  end

  defp matches?(_resource, nil), do: true

  defp matches?(resource, filter) when is_binary(filter) do
    String.contains?(String.downcase(resource), String.downcase(filter))
  end
end

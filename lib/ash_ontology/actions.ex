# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Actions do
  @moduledoc """
  The actions report's rows: one per action of every type, with its effects,
  approval posture, consequence and lineage edges — what the action declares it
  writes, who approves it, and what runs or listens to it (the edge fields,
  read from the overlay).
  """

  use Ash.Resource.Actions.Implementation

  alias AshOntology.Overlay

  @impl true
  def run(input, _opts, _context) do
    filter = Ash.ActionInput.get_argument(input, :resource)

    rows =
      Overlay.resources()
      |> Enum.filter(&matches?(&1.module, filter))
      |> Enum.flat_map(fn entry ->
        Enum.map(entry.actions, fn action ->
          %{
            resource: entry.module,
            kind: entry.kind,
            action: action["name"],
            action_type: action["action_type"],
            primary: action["primary"],
            consequence: action["consequence"]
          }
          |> Map.merge(Overlay.action_string(action))
        end)
      end)
      |> Enum.sort_by(&{&1.resource, &1.action})

    {:ok, rows}
  end

  defp matches?(_module, nil), do: true

  defp matches?(module, filter) when is_binary(filter) do
    needle = String.downcase(filter)
    haystack = String.downcase(module)
    String.contains?(haystack, needle)
  end
end

# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Preparations.Types do
  @moduledoc "Supplies `AshOntology.Type`'s rows to the simple data layer."

  use Ash.Resource.Preparation

  @impl true
  def prepare(query, _opts, _context) do
    Ash.DataLayer.Simple.set_data(query, AshOntology.Type.rows())
  end
end

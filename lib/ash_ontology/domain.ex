# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Domain do
  @moduledoc """
  The model map's domain: the ontology overlay of this build, read as rows.

  The overlay (`docs/ontology.json`) is generated from the compiled
  declarations by `mix ash_ontology.overlay` and checked in CI; this domain
  exposes it to the host's map page.

  Everything here describes the code of one build. No action reads a row of
  the application, needs a tenant, or runs as any actor beyond the reader:
  the overlay names no deployment, and the estate coverage is read off
  `ash_strangler`'s declarations and its snapshot catalog the same way.

  Hosts do not need to list this domain in their own: it declares
  `validate_config_inclusion?: false`.
  """

  use Ash.Domain, validate_config_inclusion?: false

  resources do
    resource AshOntology.Type do
      define :list_types, action: :read
      define :action_rows, action: :actions, args: [:resource]
      define :hop_rows, action: :hops
      define :estate_rows, action: :estate, args: [:resource]
    end
  end
end

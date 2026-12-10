# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Domain do
  @moduledoc "The domain the test resources are declared over."

  use Ash.Domain, validate_config_inclusion?: false

  resources do
    resource AshOntology.Test.Signals.Widget
    resource AshOntology.Test.Legacy.UserTwin
    resource AshOntology.Test.Strangler.User
    resource AshOntology.Test.Facade.WorkItem
    resource AshOntology.Test.Plain.Thing
    resource AshOntology.Test.Host.Projection
    resource AshOntology.Test.Host.Fold
  end
end

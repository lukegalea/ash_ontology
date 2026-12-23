<!-- SPDX-FileCopyrightText: 2026 Luke Galea -->
<!-- SPDX-License-Identifier: MIT -->

# AshOntology

<!-- package-card:overview:start -->

Generate a checked-in JSON description of your app's Ash resources: where their rows live, what their actions do and how they link. Browse it as a model map.

- **Status:** early. 0.1.0, git only, no release tag. ash_enterprise gates its committed file in CI.
- **On the [spectrum](https://github.com/lukegalea/ash_enterprise/blob/main/docs/manifesto/08-models-observe-declarations-decide.md#the-spectrum):** a schema or a type. It describes declarations. It decides nothing and calls no model.
- **Where it fits:** [the domain map](https://github.com/lukegalea/ash_enterprise/blob/main/docs/DOMAIN-MAP.md).

<!-- package-card:overview:end -->

The file (`docs/ontology.json`, format `ash_ontology/1`) is a projection of your compiled declarations. For each
resource you inventory, it says what kind of backing it has, where its rows live, which actions it offers, what those
actions do and how it links. `mix ash_ontology.overlay` writes it, you check it in, and `--check` fails CI when it is
out of date. Two builds of the same code give the same bytes. It names no host, port or database, and it says nothing
about a running system.

## The idea in thirty seconds

Tell the generator what to read:

```elixir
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
```

Name it in config:

```elixir
config :ash_ontology,
  source: MyApp.OntologySource,
  target: "docs/ontology.json"
```

Run `mix ash_ontology.overlay` and commit the file. Run `mix ash_ontology.overlay --check` in CI.

`backing/1` is only for backing kinds that no package declares. `config :ash_ontology, :overlay_path` names an extra
place the runtime reader looks first, ahead of the app's `priv/ontology/ontology.json` and `docs/ontology.json`.

## The model map

The package ships the read side as rows and as an A2UI surface:

- `AshOntology.Domain` has the code interfaces `list_types`, `action_rows`, `hop_rows` and `estate_rows`.
- `AshOntology.UI` is an `AshA2ui.Standalone` surface (`surface_id "ontology"`, title "Model map") over the types,
  a diagram of the hop chains, and the actions, hops and estate reports.

The package ships no policy. Your app decides who opens the surface. ash_enterprise declares one surface entry for
it, behind its builder capability and a flag that is off by default.

## Installation

Use it from git. It has no release tag.

```elixir
def deps do
  [
    {:ash_ontology, github: "lukegalea/ash_ontology"},
    # for the manifest your source returns
    {:ash_agent_tools, github: "lukegalea/ash_agent_tools", only: [:dev, :test]},
    # its dependencies ask for different tags
    {:scoped_env, github: "lukegalea/scoped_env", tag: "v0.3.0", override: true}
  ]
end
```

- **Elixir** 1.20 or later, and Ash 3.40 or later.
- It brings `ash_strangler`, `ash_agent`, `ash_oban`, `ash_a2ui` and `ash_postgres` with it. `ash_agent` in turn
  brings `ash_ai` and `req_llm`.
- The `scoped_env` override is needed because `ash_a2ui` asks for `v0.3.0` and `ash_agent` for `v0.2.0`.
- `ash_agent_tools` requires `ash_induction`, which is
  [source-available, not open source](https://github.com/lukegalea/ash_induction/blob/main/LICENSES/LicenseRef-Individual-Use-1.0.txt):
  an organisation needs a separate written licence to use it.
- If you pin `ash_agent` to a commit, add `override: true` to it, as ash_enterprise does.

## Works with

<!-- package-card:works-with:start -->

| With | You get | How it arrives | Where they join |
|---|---|---|---|
| `ash_strangler` | Backing kinds, hop chains and legacy column coverage for strangled and facade resources. | required dependency | [code](lib/ash_ontology/generator.ex) |
| `ash_agent` | The declared effects of each action in the file. | required dependency | [code](lib/ash_ontology/generator.ex) |
| `ash_oban` | The triggers and scheduled actions that run each action. | required dependency | [code](lib/ash_ontology/generator.ex) |
| `ash_a2ui` | The model map as a screen. | required dependency | [code](lib/ash_ontology/ui.ex) |
| `ash_agent_tools` | The semantic manifest a source returns to the generator. | development and tests | [code](lib/ash_ontology/source.ex) |

<!-- package-card:works-with:end -->

## What it adds

<!-- package-card:surfaces:start -->

| Surface | Kind |
|---|---|
| [`mix ash_ontology.overlay [--check]`](lib/mix/tasks/ash_ontology.overlay.ex) | mix task: write or verify the file |
| [`AshOntology.Source`](lib/ash_ontology/source.ex) | behaviour your app implements |
| [`AshOntology.Overlay`](lib/ash_ontology/overlay.ex) | runtime reader of the file |
| [`AshOntology.Domain`](lib/ash_ontology/domain.ex) | code interfaces over the model map rows |
| [`AshOntology.UI`](lib/ash_ontology/ui.ex) | A2UI surface |

<!-- package-card:surfaces:end -->

## See it working

<!-- package-card:journeys:start -->

A worked example that CI runs: [`test/ash_ontology/generator_test.exs`](test/ash_ontology/generator_test.exs).

<!-- package-card:journeys:end -->

## What it does not do

<!-- package-card:limits:start -->

- It describes the code of one build. It attests nothing about a running system.
- It has no policies. Anyone your app lets open the model map sees the whole of it.
- It describes only the resources your source lists.
- It does not build the semantic manifest itself: your source supplies it.
- No installer and no release tag.

<!-- package-card:limits:end -->

## Guides

- [Usage rules](usage-rules.md): the rules for the generated file, the generator and the model map.

## Modules

| Module | What it is |
|---|---|
| `AshOntology.Document` | the format and its writer: key order, canonical form, digest, drift report |
| `AshOntology.Source` | the behaviour a host implements to feed the generator |
| `AshOntology.Generator` | builds the overlay document from a source |
| `AshOntology.Overlay` | the runtime reader: paths, entries, estates, readable strings |
| `AshOntology.Type` and friends | the model map's rows, reports and diagram |
| `AshOntology.UI` | the A2UI surface over those rows |
| `Mix.Tasks.AshOntology.Overlay` | `mix ash_ontology.overlay [--check]` |

## Licence

MIT. See [LICENSE](https://github.com/lukegalea/ash_ontology/blob/main/LICENSE).

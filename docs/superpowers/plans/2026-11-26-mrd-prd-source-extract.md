# MRD and PRD source extract

Ian's recorded positions on why llmagent exists and what it must be, pulled
from the vault and the repo for `arch/mrd.md` and `arch/prd.md`. Each block
is one claim with its citation. `speaker: ian` blocks are Ian's own words.
`speaker: model` blocks are a model's elaboration that Ian did not reject;
they are never attributed to Ian. Vault paths are relative to
`~/Documents/remote.vault.001/src/`. Ghost-conversation paths abbreviate
`003 Technology/90-99/99 conversations with the ghost/` as `GHOST/`; the
check in `test/tcl/mdlint_test.tcl` expands it.

## Product concept

### A personal factory that converts ideas to reality

- source: 202 Personal Information Architecture/software factory.md
- date: 2026-01-02
- speaker: ian
- supplies: mrd-concept

> This is a personal autonomated software factory. It makes software for
> people. Usually one person. Occasionally 100 people. Rarely 10000 people.
> Never more. If we need more, we distribute and federate, because
> interoperability is infrastructural.

### Departments: design studio, simulation lab, IR, generation, packaging

- source: 202 Personal Information Architecture/software factory.md
- date: 2026-01-02
- speaker: ian
- supplies: mrd-concept

> The design studio captures intent and gives it structure and constraint
> before passing it to the simulation lab ... encoded as an Abstract Syntax
> Tree that freezes the concept into an immutable artifact ... we can now
> generate all of the artifacts to instantiate the concept into reality:
> code, configs, schema, docs, etc.

### Time-efficient first, dollar-efficient via lagging technology

- source: 099 Katachora/90-99/99 Conversations with LLMs/Automated Software Factory.md
- date: 2026-01-02
- speaker: ian
- supplies: mrd-concept

> i need a plan to build an autonomated software factory so that I can
> convert ideas to reality in time-efficient ways. Ideally, it would be able
> to do this in dollar-efficient ways, too by utilizing lagging technology
> whenever possible.

### Intent is the raw material, in machine-readable forms

- source: 000 Zettelkasten/20260715235136 Intent-first factory design.md
- date: 2026-07-15
- speaker: model
- supplies: mrd-concept

> A factory's raw material is intent, expressed in strict, machine-readable
> forms: YANG-like schemas for data models, explicit state machines/Petri
> nets for action models, and Gherkin-style acceptance tests. Avoiding prose
> ensures minimal human ceremony.

### The pipeline: specify, generate, materialize into the framework

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-concept

> yeah -- I try to specify up front, then generate to the specification, and
> then materialize the tools into the framework

### Specs are factory artifacts, independent of the agent framework

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-concept

> the specs are also generated, through much the same model, but independent
> of the agent framework, so they show up as artifacts at the factory, not as
> a process in the factory that leads into the generation of the framework.

### Design artifacts are the blueprints and the critic's instructions

- source: GHOST/Agentic Engineering Frustrations.md
- date: 2026-06-16
- speaker: ian
- supplies: mrd-concept

> data models, action models, diagrams as code, and acceptance tests that
> should be the artifacts of the conversational design phase and the input
> of the build phase, providing both the blueprints and the governance and
> instructions for the critic in the actor-critic model

## Market problem

### Existing harnesses are a mass of Python being monetized

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-problem

> these various agent frameworks and harnesses are, shall we say, hot
> garbage. They've thrown a mass of python at the wall to see what sticks,
> and now they're trying to monetize the shit out of it.

### It is just a loop with listeners; we have done this for decades

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-problem

> it is possible to abstract out the problem and be disciplined about it.
> It's just a loop with a bunch of things that listen to or write to the
> loop: we've been doing that for decades.

### Engineering has moved into markdown and lost its good parts

- source: GHOST/Agentic Engineering Frustrations.md
- date: 2026-06-16
- speaker: ian
- supplies: mrd-problem

> instead of designing software with whiteboards and humans and building
> them with programming languages and test suites, we do it by ourselves
> with markdown. it is so tedious...

### Every tool release forces a re-calibration

- source: GHOST/Agentic Engineering Frustrations.md
- date: 2026-06-16
- speaker: ian
- supplies: mrd-problem

> that's not what any tool thinks is how to do it, so every new release
> requires a re-calibration and that adds to the tedium.

### No tools exist to build this without a factory from scratch

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-problem

> I've been typing into your chat window for two fucking years and we've
> thought exercised every single piece of this problem ... but no tools exist
> to help me build this without building my own software factory from
> scratch. that also seems like a bottleneck no one cares to fix.

### Vendors chose bad software; the authority problem was already solved

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-problem

> we've already got the framework and structure for authorizing personal
> digital agents, but because the nerds in FAANG-land don't read real books
> or study the humanities, they're going to re-invent it under
> move-fast-and-break-things-to-maximize-shareholder-value constraints?

### Hosted frameworks do not follow specifications

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-problem

> I am using parts of the methodology to build things with hosted llms, with
> mixed success -- the frameworks and harnesses don't follow the
> specifications as well -- or as intuitively -- as I want.

### Vendor tool-calling APIs are RMI in disguise

- source: arch/2026-05-19-orchestration-and-the-role-of-llms.md
- date: 2026-05-19
- speaker: ian
- supplies: mrd-problem

> this tool calling api is, technically, hot garbage. the mcp tool calling is
> better, but still shit. at the end of the day, this is just rmi dressed up
> to not set off all the rmi alarms. which is to say that we don't need to
> be beholden to either of these if we have a better way

## Target market and motive

### Foundations for local LLMs before the vendors enshittify

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-market

> i'm just trying to lay the foundations for local llms so that when OpenAI
> and Anthropic enshittify themselves to make their IPO pop in the fall I can
> still have the tools that work for me.

### The want: an e-butler that dispatches the factory

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-market

> I really do want to spend an hour in conversation and then dispatch my
> software manufacturing factory to build my idea -- not as a prototype, but
> as personal, production software that is safe enough to live on the
> internet.

### Archetype: send my man around to settle the accounts

- source: GHOST/Daemon vs Agent.md
- date: 2026-01-02
- speaker: ian
- supplies: mrd-market

> i think of the Victorian London gentleman who will "send my man around to
> settle the accounts" as the archetypical vignette of how personal digital
> agents should work.

### Scale is an anti-pattern; self-similarity is how you grow

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-market

> scale is an anti-pattern. we don't need scale when we stop centralizing the
> fuck out of every little piece of the puzzle in the name of efficiency or
> control ... self-similarity is the only way to scale up, but it costs you
> control at a rate inverse to growth.

## Product requirements (market needs)

### Tools register their abilities: a data model and an action model

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-requirements

> the tools need to be able to register their abilities just like mcp
> servers -- a datamodel defines what they are, and action model defines what
> they can do, etc... exec is to agents what cdata is to xml.

### Formats: edn, YANG, coloured Petri nets

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-requirements

> i use edn for things that people typically use json for, and I use yang
> for data models and colored petri nets for action models.

### Doctrine as the baseline, not the ceiling

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-requirements

> There was nothing that didn't have a procedure. and that structure gave us
> the power to "improvise, adapt, and overcome" because it was the baseline,
> not the ceiling.

### Reliable systems make better humans, not the reverse

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-requirements

> you do not get reliable systems by hoping for better humans, you get better
> humans by building reliable systems for humans to be better within.

### Authority has a floor and a ceiling before rank or role

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-requirements

> whether you are authorized by enlistment, warrant, or commission determines
> the floor and ceiling of your authority to do anything. rank, role,
> mission, etc, then come into effect after that is established.

### Guardrails, not prompts

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-requirements

> I don't trust that this is "just about the prompt" so we need better
> guardrails, correct?

### Known patterns: capability kernel, let it crash, zero trust, BDD

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-requirements

> the capability kernel sounds like a finite state machine or a policy
> enforcement point ... "let agents escalate" sounds like "let processes
> crash" in Erlang ... authority bound to identity and time sounds like zero
> trust ... planner-executor sounds like supervisor-actor ... tests not
> principles sounds like BDD/TDD 101

### Agents perform jobs under policy, within context

- source: arch/jobs are to tasks as policy is to rules.md
- date: 2026-03-21
- speaker: ian
- supplies: mrd-requirements

> if agents are there to perform jobs constrained by policy within context,
> then they need to be able to perform tasks, follow rules, and use
> affordances.

### Local, private, paid-for model servers; prompted with tests

- source: GHOST/Elixir and LLMs.md
- date: 2026-01-12
- speaker: ian
- supplies: mrd-requirements

> it's calling against a local, private, paid for model server ... it gets
> prompted with tests -- it runs until the tests pass.

### The bootstrap: let the framework chew on problems without me

- source: GHOST/Why open source hasn't solved agent framework problems.md
- date: 2026-06-29
- speaker: ian
- supplies: mrd-requirements

> that's the bootstrap in and of itself -- get the framework functional, and
> let it chew on problems without me being the bottleneck.

## Differentiation

### Orchestration is scheduling tasks to performers

- source: arch/2026-05-19-orchestration-and-the-role-of-llms.md
- date: 2026-05-19
- speaker: ian
- supplies: mrd-differentiation

> an llm can be the orchestrator (but it doesn't have to be) and the
> orchestrator can orchestrate llms just like any other tool or resource ...
> orchestration, to me, is about scheduling tasks to task performers and
> disaggregating flows into task-sized things and distributing them for
> scheduling.

### LLMs are the help, not the stars

- source: arch/2026-05-19-orchestration-and-the-role-of-llms.md
- date: 2026-05-19
- speaker: ian
- supplies: mrd-differentiation

> we have this orchestration framework that already does most of that and
> what we really need to do is make it suitable for llms to ride along with
> the tools we're orchestrating and stop making them the stars of the show,
> because they really aren't. they are the help.

### The stack: job, orchestrator, plan, scheduler, task, performer

- source: arch/2026-05-19-orchestration-and-the-role-of-llms.md
- date: 2026-05-19
- speaker: model
- supplies: prd-vocabulary

> job (a thing to be done) → orchestrator (decomposes job → plan) → plan
> (sequence/graph of tasks) → scheduler (routes tasks to performers) → task →
> task performer (function, LLM, sub-orchestrator, external service,
> human-in-the-loop)

### Know when not to use the LLM

- source: arch/2026-05-19-orchestration-and-the-role-of-llms.md
- date: 2026-05-19
- speaker: ian
- supplies: mrd-differentiation

> LLMs are non-deterministic, in part because they have a many-roads kind of
> input function, and that is a powerful thing when you want it, but it also
> means that when you don't want it, you need to be able to know when *not*
> to use the llm.

### A tool is a definite actor; the LLM rides along

- source: arch/2026-05-19-orchestration-and-the-role-of-llms.md
- date: 2026-05-19
- speaker: ian
- supplies: mrd-differentiation

> this tool exists, it is a definite actor with determiniant results, which
> makes it better than the llm at what it does. we are just asking the llm to
> ride along with the tool and get value from it, right?

### Swarms of one-tool agents, not super-agents

- source: arch/2026-05-19-orchestration-and-the-role-of-llms.md
- date: 2026-05-19
- speaker: ian
- supplies: mrd-differentiation

> let the agent be a supervisor for sub agents and keep
> one-tool-per-agent-at-a-time as a rule. we aren't trying to make
> super-agents, we're trying to make swarms.

### Take advertisements at face value; Postel at the edge

- source: arch/2026-05-19-orchestration-and-the-role-of-llms.md
- date: 2026-05-19
- speaker: ian
- supplies: mrd-differentiation

> the advertisement is the advertiser telling us that the endpoint supports
> something; don't second-guess that — liberal in what we accept,
> conservative in what we send.

### Agent versus daemon: the LLM is the only difference

- source: GHOST/Daemon vs Agent.md
- date: 2026-01-02
- speaker: ian
- supplies: prd-vocabulary

> Agent simply means a computer program that is using a Large Language Model
> and works without human supervision to complete a task on behalf of
> something else. Compare this to Daemon, which is a computer program that
> doesn't use a Large Language Model

### Why BEAM: the languages that permanently solve problems

- source: GHOST/Elixir and LLMs.md
- date: 2026-01-12
- speaker: ian
- supplies: mrd-differentiation

> any language besides LISP, C/C++, Erlang/Elixir, and TCL is going to waste
> their time on any but a tiny proportion of the work ... these are languages
> to permanently solve problems

### A dark factory is a stateful simulation, ECS-shaped

- source: GHOST/Agentic Dark Factory ECS.md
- date: 2026-06-16
- speaker: ian
- supplies: mrd-differentiation

> isn't an agentic "dark factory" more like a game than not? why aren't we
> seeing more ECS type toolchains for building agentic frameworks &
> harnesses?

### Every action is both a trigger and a target

- source: 000 Zettelkasten/20260715151803 Event-Driven Automation for Agentic Factories.md
- date: 2026-07-15
- speaker: model
- supplies: prd-fr

> This turns LLMAgent's event bus into a reactive system where every action
> is both a trigger and a target for automation, improving both observability
> and governance.

### Rule and policy execution must be observable and replayable

- source: 000 Zettelkasten/20260715151808 Explicit Systems for Rule and Policy Execution.md
- date: 2026-07-15
- speaker: model
- supplies: prd-nfr

> Systems should be observable (emit start/complete events) and replayable,
> allowing Agento to inspect or replay how the world changed.

## Success metrics

### Success is boring

- source: GHOST/Elixir and LLMs.md
- date: 2026-01-12
- speaker: ian
- supplies: mrd-metrics

> its boring. but I guess that's a good thing. I just feel a kind of
> dissonance watching these kids on stage talking about all the building they
> did to make agents or skills or mcps or whatever work

### Take the tedium out of the foreground

- source: GHOST/Agentic Engineering Frustrations.md
- date: 2026-06-16
- speaker: ian
- supplies: mrd-metrics

> what I need is to take the tedium out of the foreground and make it look
> like magic.

### Nothing asked for should be un-modeled

- source: GHOST/Agentic Engineering Frustrations.md
- date: 2026-06-16
- speaker: ian
- supplies: mrd-metrics

> an autoassembled data model library of the world.... with the goal being
> that nothing you could ask for would be "un-modeled". and that pattern
> could also be applied to the action models.

## Design specs (Ian-approved documents)

### Tuple space is the BEAM differentiator for coordination

- source: docs/superpowers/specs/2026-04-10-tuple-space-design.md
- date: 2026-04-10
- speaker: ian
- supplies: prd-fr

> Provide a shared coordination primitive for LLMAgent agents using
> Linda/JavaSpaces semantics. Agents write, read, and take tuples from named
> spaces using pattern matching.

### Agent orchestration: composable primitives, not a monolith

- source: docs/superpowers/specs/2026-04-11-agent-orchestration-design.md
- date: 2026-04-11
- speaker: ian
- supplies: prd-fr

> Two new tools that let a root agent create, command, and coordinate child
> agents. Lifecycle management lives in an Agent tool. All communication
> flows through the existing tuple space via a new TupleSpace tool.

### MCP tools dispatch identically to native tools

- source: docs/superpowers/specs/2026-04-10-mcp-client-design.md
- date: 2026-04-10
- speaker: ian
- supplies: prd-fr

> An agent should be able to use an MCP tool identically to a native tool —
> same dispatch path, same result format, same event emission. This
> addresses the "extension model" gap.

### Tool discovery is service discovery, done seriously

- source: docs/superpowers/specs/2026-05-03-tool-discovery-design.md
- date: 2026-05-03
- speaker: ian
- supplies: prd-fr

> Tool discovery is a special case of service discovery — the same problem
> the field has been bad at for fifty years ... It defines the registry layer
> and the three-layer self-description record (operational / constraint /
> affordance).

### LLM endpoints are discovered, not configured

- source: docs/superpowers/specs/2026-05-07-mdns-llm-discovery.md
- date: 2026-05-07
- speaker: ian
- supplies: prd-fr

> The agent currently has a single LLMClient.OpenAI pinned to one api_host
> via app config — adding more endpoints means hand-editing config, and
> endpoints come and go (laptops sleep, models swap).

### Discovered local commands must be invokable through a binding adapter

- source: docs/superpowers/specs/2026-08-05-exec-binding-adapter-design.md
- date: 2026-08-05
- speaker: ian
- supplies: prd-fr

> No adapter is registered for the :exec binding kind ... every discovered
> command is visible but not invokable.

### Policies act through substrate tools under the dispatcher

- source: docs/superpowers/specs/2026-10-02-anemos-verbs-design.md
- date: 2026-10-02
- speaker: ian
- supplies: prd-fr

> every %ToolAd{} in LLMAgent.Tools.Discovery is a tool with a coordinate,
> actions, kinds, and per-action idempotency and blast radius, and
> LLMAgent.Tool.Dispatcher already decides, under a %Policy{}, whether a
> caller may use it. None of that reaches a policy.

### Every emit is a message; every when is a subscription

- source: docs/superpowers/specs/2026-10-02-anemos-events-design.md
- date: 2026-10-02
- speaker: ian
- supplies: prd-fr

> A rule begins with `when EVENT`, and nothing on this machine produces one.
> ... "Every emit is a message. Every when is a subscription."

### The hub: one always-on service, every turn under a Policy

- source: docs/superpowers/specs/2026-10-02-private-llm-hub-design.md
- date: 2026-10-02
- speaker: ian
- supplies: prd-fr

> One always-on local service that coding clients point at instead of a
> vendor, and that fronts the private LLMs on this network ... one canonical
> turn sits in the middle, and every turn flows through
> LLMAgent.Tool.Dispatcher.generate under a %Policy{}.

### Native function calling was the inverted framing

- source: docs/superpowers/specs/2026-05-19-native-function-calling.md
- date: 2026-05-19
- speaker: ian
- supplies: prd-open

> The spec was committed mid-session; the brainstorming that followed largely
> supersedes its framing. (From the essay's preamble, same date.)

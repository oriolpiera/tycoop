# Political and Organizational Systems

## 1. Design goal
Represent different socialist and cooperative traditions through meaningful institutions and mechanics. Avoid turning them into simplistic factions or cosmetic bonuses.

The game has a clear collective and egalitarian premise, while allowing different ways to organize collective life.

## 2. Organizational principles
These principles can be combined.

### Democratic planning
Community institutions set shared priorities and coordinate resources across sectors.
Potential strengths: coordination, long-term projects, ability to address system-wide shortages.
Potential tensions: information bottlenecks, slow revisions, risk of bureaucratic concentration.

### Worker cooperatives
Production units are governed by their workers.
Potential strengths: workplace autonomy, engagement, local knowledge.
Potential tensions: coordination between units, uneven investment capacity, negotiation overhead.

### Libertarian self-management
Local groups make decisions directly and coordinate through voluntary federation and delegates.
Potential strengths: autonomy, participation, local responsiveness.
Potential tensions: coordination at scale, time required for consensus, uneven capacity between communities.

### Democratic socialism
Public institutions and representative democratic processes coordinate essential services and investment.
Potential strengths: legitimacy, universal provision, ability to coordinate large-scale services.
Potential tensions: slower electoral cycles, representation gaps, competing priorities.

### Ecosocialism
Economic priorities are constrained by ecological limits and long-term environmental wellbeing.
Potential strengths: resilience, resource stewardship, lower ecological damage.
Potential tensions: some projects take longer, difficult trade-offs where immediate needs conflict with long-term limits.

These are design hypotheses to explore, not claims that every historical implementation has identical outcomes.

## 3. Institutions
Potential institutions:
- Local assembly.
- Worker council.
- Cooperative board.
- Public service council.
- Planning committee.
- Federation council.
- Ecological stewardship group.

Institutions should have functions, decision scope, accountability and participation costs.

## 4. Governance attributes
Possible measurable attributes:
- Participation.
- Coordination capacity.
- Local autonomy.
- Transparency.
- Accountability.
- Decision latency.
- Administrative overhead.

Do not collapse all governance quality into one “democracy” score. Keep the model small initially and add attributes only when gameplay needs them.

## 5. Decision mechanics
A proposal should contain:
- Problem or opportunity.
- Options.
- Resource cost.
- Expected effects.
- Decision method.
- Outcome and explanation.

Decision methods may include direct vote, delegated decision, worker council decision or local autonomy within agreed rules.

The player is a facilitator/organizer, not an omnipotent ruler. The UI should frame decisions as proposals, mandates and priorities.

## 6. Conflicts and safeguards
Later systems may model:
- Low participation.
- Administrative concentration.
- Local-central disagreement.
- Unequal workload.
- Underrepresented needs.
- Conflicts between production and ecology.

Include corrective mechanisms:
- Recallable delegates.
- Transparent reports.
- Audits.
- Rotating responsibilities.
- Appeals and reconsideration.
- Federated negotiation.

Avoid making bureaucracy or disagreement an automatic punishment. They are challenges that institutions can manage well or poorly.

## 7. Policy combinations
Examples:
- Worker-managed factories + democratically planned investment.
- Autonomous neighbourhoods + federation-wide ecological limits.
- Public healthcare + cooperative food production.
- Local direct democracy + delegated technical coordination.

Policies should interact through defined modifiers and constraints. Avoid stacking arbitrary percentage bonuses.

## 8. Implementation notes

**M6 (assemblies and basic policies):** Two initial measurable indicators—participation and coordination—are derived from Assembly hall level, population and active decisions. Basic policy settings (work organization, food sharing), one-time proposals (workshop charter, neighbour solidarity) and triggered events (first shared harvest, storm damage) are data-driven in `data/governance.json`; choices have visible trade-offs and modify simulation values. See D-027 to D-030 and `docs/PLAN_M6.md`.

**M7 (organizational approaches):** Composable institutional principles are modelled as adoptable/withdrawable approaches—democratic planning, worker cooperatives, self-management and federation, representative institutions—each with transparent positive/negative modifiers. Combining approaches beyond one applies coordination overhead (5% per extra), keeping coordination-heavy and participation-heavy combinations viable without a universal winner. See D-031 to D-034 and `docs/PLAN_M7.md`.

**M12 (federation):** Three member communities keep independent stocks, production and decisions; cooperation happens through explicit transfers and voluntary shared projects coordinated by a federation council. Cooperation gives clear benefits while preserving local autonomy (no automatic pooling/extraction). See D-048 to D-050 and `docs/PLAN_M12.md`.

## 9. Educational content
Optional short explainers can introduce concepts and historical examples. Keep these separate from fictional mechanics and cite sources in the game if factual historical content is included.

Do not require reading political explanations to play.

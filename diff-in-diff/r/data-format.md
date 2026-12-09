# DiD Data Format
Expected structure for Difference-in-Differences analysis.

## Expected Columns
- `id`: Unit identifier (entity/person/city).
- `year`: Time period indicator.
- `treat`: Binary (1 if unit is in the treated group, 0 otherwise).
- `post`: Binary (1 if period is after treatment onset, 0 otherwise).
- `outcome_y`: Numeric continuous outcome.
- `cohort`: Year of first treatment (for staggered adoption).

## Contexts
- **2x2 DiD**: Two groups (treated/control), two periods (pre/post).
- **TWFE (Two-Way Fixed Effects)**: Multiple groups, multiple periods, potential staggered adoption.

## Real-world Data Examples
- `causaldata::aple`
- `causaldata::AH_polite`
- [[04_Literatura_e_Fichamentos/DiD/FICHAMENTO_Card_Krueger_1994_Minimum_Wages_Employment.md|Card & Krueger (1994)]] New Jersey Fast Food case.

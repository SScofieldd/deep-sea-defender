# MNF-01 | Intermediate subsea engineering learning module
Powered by Roshan — V4

The in-game model represents an illustrative four-well cluster production manifold with separate production and test headers, two branch routing valves per inlet, outlet hubs, an SCM, hydraulic flying leads, a P/T transmitter, ROV interfaces, protective frame, lifting points and a mudmat. It is not a vendor drawing, qualified design, P&ID, fabrication model or operational procedure. Dimensions, capacity, ratings, loads and equipment count are illustrative or unspecified. Repair actions and combat are fictional; no real pressurized equipment should be operated using this game.

## Architecture overview
- Cluster production manifold: collects streams from separate well trees through jumpers.
- Template manifold: integrated into a multiwell template arrangement.
- Water or gas injection manifold: distributes injection fluid to designated wells.
- Inline manifold / tie-in: provides branches along a flowline.
- Pipeline-end manifold (PLEM): provides routing, isolation or multiple connections at a pipeline end. A PLET is a pipeline-end termination/interface and is not necessarily a multi-branch manifold.
- Specialized arrangements may include test/metering, sampling, chemical distribution, or subsea isolation. Actual architecture follows field requirements.

## Intermediate design checklist
| Topic | Inputs / engineering considerations |
|---|---|
| Design basis | Well count, fluid composition, pressure/temperature envelope, flow rates, design life, water depth, seabed and environment, expansion requirements |
| Process | P&ID, routing and isolation philosophy, hydraulic capacity and pressure drop, transient and multiphase flow, flow assurance (hydrate/wax/corrosion/erosion as applicable), chemical and thermal management |
| Mechanical | Pressure containment and applicable differential pressure cases, piping stress, fatigue, materials and seals, valve/connector qualification, manufacturing tolerances |
| Controls | SCM/distribution architecture where applicable, hydraulic/electric interfaces, power and communications, instrumentation, reliability and maintainability |
| Structural and geotechnical | Weight and buoyancy, centre of gravity, operating and installation loads, connector loads, protection, fatigue, bearing/settlement/sliding/overturning/scour as applicable |
| Installation | Transport, lift and lowering design, rigging and lift points, vessel and equipment limits, landing/alignment, interface loads, contingency and recovery |
| Intervention | ROV access and tooling envelope, retrievability, visibility, access to connectors and controls |
| Verification | Applicable standard editions and project specifications, analyses, inspections, material records, pressure/leak and functional testing, FAT/SIT and documented acceptance as applicable |

The ten-question game assessment requires correct answers with explanatory feedback. It does not calculate or verify a design pressure, pipe size, load rating, foundation capacity or safety integrity level.

## Public background references (checked December 2026)
- TechnipFMC, [Manifolds](https://www.technipfmc.com/en/what-we-do/subsea/subsea-systems/Well-control/Manifolds) — configurable manifold and tie-in architectures.
- SLB OneSubsea, [Subsea manifolds](https://www.onesubsea.slb.com/products-and-services/subsea-field-development/subsea-production-systems/subsea-manifolds) — applications, cluster and template structures, connection options.
- SLB OneSubsea, [SPS control systems](https://www.onesubsea.slb.com/products-and-services/subsea-field-development/subsea-production-systems/sps-control-systems) — control and monitoring, hydraulic and electric architectures.
- [API RP 17P, 2026 listing](https://www.bsbedge.com/standard/subsea-structures-and-manifolds-api-rp-17p-2026/API-RP-17P-2026) — scope of recommended practice for subsea structures and manifolds. Obtain the applicable authorized edition for actual engineering.
- [ISO 13628-15:2011](https://www.iso.org/standard/45993.html?browse=tc) — historical reference only; ISO marks this standard withdrawn. Component-specific requirements and current project codes must be verified separately.

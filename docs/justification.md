## Dataset Selection & Social/Environmental Justification

1. What real-world issue does this dataset help address?

The dataset simulates continuous water quality monitoring from IoT sensors across multiple watersheds. It helps address the problem of insufficient and infrequent water quality measurements that impede early detection of contamination events, eutrophication, and other risks to aquatic ecosystems and public health.

2. Who benefits from analyzing it?

- City and regional planners can use trends and hotspots to prioritize infrastructure and treatment investments.
- Environmental agencies can detect contamination events earlier and enforce regulations.
- Public health authorities can respond to events that present risks to drinking water or recreational uses.
- Researchers and NGOs studying long-term environmental change and climate impacts on water resources.

3. Why is ELT an appropriate approach for this dataset?

ELT is appropriate because (1) the dataset grows continuously over time and preserves raw sensor readings; (2) raw data must be retained as evidence of sensor readings and for historical auditing; (3) transformation logic (cleaning rules, WQI calculations and aggregation windows) may evolve as domain understanding improves; and (4) push-down SQL transformations in the warehouse allow efficient aggregation and scaling by leveraging database optimizations (partitioning, indexes, and parallelism).

# 05 Other Samples

Additional feature samples for RTL transformation, hierarchical manipulation, and signal analysis, plus a legacy reference script.

## Feature Samples

| Script | Description | Output Directory |
| :--- | :--- | :--- |
| `buffer_insertion.rb` | Inserts buffer instances (`BUFWRAP`) at module ports and instance ports (`BufferInsertion`). | `samples/05_other_samples/output/buffer_insertion/` |
| `hierarchical_through_port.rb` | Pulls internal nets from a lower hierarchy up to the top level (`HierarchicalThroughPort`). | `samples/05_other_samples/output/hierarchical_through_port/` |
| `rebuild_structure.rb` | Regroups lower-level instances into a new submodule (e.g., power domain) and exports connectivity CSV (`ModuleRefactoring`). | `samples/05_other_samples/output/rebuild_structure/` |
| `expand_generate_block.rb` | Expands Verilog `generate` blocks with an overridden parameter value (`expandGenerateBlock`). | `samples/05_other_samples/output/expand_generate_block/` |
| `parse_signal_list_hier.rb` | Traverses hierarchy and exports ports, signals, instances, and cross-references to JSON using `parse_parameter.json`. | `samples/05_other_samples/output/parse_signal_list_hier/` |
| `parse_signal_list.rb` | Parses a module, expands `generate` blocks, and prints ports, variables, and instances to stdout. | *(stdout)* |

## Legacy Reference

| Script | Description | Output Directory |
| :--- | :--- | :--- |
| `legacy/top_module_generation.rb` | Older top-module generation sample using `TopGenerator` directly (including `OutputMux` / `InputDemux` and inline HDL merging). Kept for reference only; for new designs, use `ModuleGenerator` in [`../01_basic_usage/`](../01_basic_usage/). | `samples/05_other_samples/output/top_module_generation/` |

## How to Run

Each script can be executed from the repository root or from this directory:

```bash
ruby samples/05_other_samples/buffer_insertion.rb
ruby samples/05_other_samples/hierarchical_through_port.rb
ruby samples/05_other_samples/rebuild_structure.rb
ruby samples/05_other_samples/expand_generate_block.rb
ruby samples/05_other_samples/parse_signal_list_hier.rb samples/05_other_samples/parse_parameter.json
ruby samples/05_other_samples/parse_signal_list.rb

# Legacy reference
ruby samples/05_other_samples/legacy/top_module_generation.rb
```

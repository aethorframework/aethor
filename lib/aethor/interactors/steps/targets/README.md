# Target steps

Print what extensions add to `aethor status` besides the stack's services (`extension.target`).

- **Goes here:** the summary lines of `aethor status` (`summary.rb`), one target's detail for `aethor status NAME`
  (`detail.rb`) and its rebuild for `aethor rebuild NAME` (`rebuild.rb`).
- **Not here:** which target a name means (`cli/target_lookup.rb`), or what a target is (`extensions/target.rb`).

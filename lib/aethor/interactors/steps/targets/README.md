# Target steps

Print what extensions add to `aethor status` besides the stack's services (`extension.target`).

- **Goes here:** one target's detail for `aethor status NAME`
  (`detail.rb`) and its rebuild for `aethor rebuild NAME` (`rebuild.rb`).
- **Not here:** the targets' rows in the frame of `aethor status` (`../stack/frame.rb`), which target a name means (`cli/target_lookup.rb`), or what a target is (`extensions/target.rb`).

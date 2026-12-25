import 'package:hooks/hooks.dart';
import 'package:native_toolchain_rust/native_toolchain_rust.dart';

/// Compiles the Rust engine for whichever device or test host needs it.
void main(List<String> args) async {
  await build(args, (input, output) async {
    await const RustBuilder(
      assetName: 'src/engine/generated/frb_generated.io.dart',
      cratePath: '../../engine/ffi',
    ).run(input: input, output: output);
  });
}

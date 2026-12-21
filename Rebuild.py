from pathlib import Path
import argparse, os, shutil, struct, subprocess, tempfile, zipfile

ATTR_TARGET = 0x01010270
SIGNATURE_SUFFIXES = ('.RSA', '.DSA', '.SF', '.EC')

def patch_manifest(data: bytearray) -> None:
    if data[:4] != b'\x03\x00\x08\x00': raise ValueError('Manifest is not Android binary XML')
    pos, found, target_name_idx = 8, False, None
    while pos + 8 <= len(data):
        typ, header_size, size = struct.unpack_from('<HHI', data, pos)
        if size < 8 or pos + size > len(data): raise ValueError(f'Invalid AXML chunk at {pos}')
        if typ == 0x0180:
            ids = struct.unpack_from('<' + 'I' * ((size - header_size) // 4), data, pos + header_size)
            if ATTR_TARGET in ids: target_name_idx = ids.index(ATTR_TARGET)
        if typ == 0x0102:
            attr_start = struct.unpack_from('<H', data, pos + 24)[0]
            attr_size, attr_count = struct.unpack_from('<HH', data, pos + 26)
            base = pos + 16 + attr_start
            for i in range(attr_count):
                at = base + i * attr_size
                name_idx = struct.unpack_from('<I', data, at + 4)[0]
                if name_idx == target_name_idx and target_name_idx is not None:
                    value_size, _, value_type, _ = struct.unpack_from('<HBBI', data, at + 12)
                    if value_size != 8 or value_type != 0x10: raise ValueError('targetSdkVersion is not a compiled integer')
                    struct.pack_into('<I', data, at + 16, 36); found = True
        pos += size
    if not found: raise ValueError('targetSdkVersion attribute not found')

def run(cmd): subprocess.run([str(x) for x in cmd], check=True)

def main():
    ap = argparse.ArgumentParser(description='Patch targetSdkVersion to 36, align and debug-sign an Android APK.')
    ap.add_argument('input', type=Path); ap.add_argument('output', type=Path)
    ap.add_argument('--sdk', type=Path, default=Path(os.environ.get('ANDROID_SDK_ROOT') or os.environ.get('ANDROID_HOME') or Path(os.environ.get('LOCALAPPDATA', '')) / 'Android' / 'Sdk'))
    ap.add_argument('--keystore', type=Path, default=Path(os.environ.get('SCRAPYARD_KEYSTORE') or Path(__file__).parent / '.local' / 'editor_data' / 'keystores' / 'debug.keystore'))
    args = ap.parse_args(); build = args.sdk / 'build-tools' / '35.0.0'
    align, signer = build / 'zipalign.exe', build / 'apksigner.bat'
    for tool in (align, signer, args.keystore):
        if not tool.exists(): raise FileNotFoundError(tool)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        unsigned, aligned, signed = (Path(td) / n for n in ('unsigned.apk', 'aligned.apk', 'signed.apk'))
        with zipfile.ZipFile(args.input) as src, zipfile.ZipFile(unsigned, 'w') as dst:
            for info in src.infolist():
                if info.filename.upper().startswith('META-INF/'):
                    name = Path(info.filename).name.upper()
                    if name == 'MANIFEST.MF' or name.endswith(SIGNATURE_SUFFIXES): continue
                content = src.read(info.filename)
                if info.filename == 'AndroidManifest.xml':
                    patched = bytearray(content); patch_manifest(patched); content = bytes(patched)
                dst.writestr(info, content)
        run([align, '-f', '-P', '16', '4', unsigned, aligned])
        run([signer, 'sign', '--ks', args.keystore, '--ks-pass', 'pass:android', '--key-pass', 'pass:android', '--out', signed, aligned])
        run([signer, 'verify', '--verbose', signed])
        shutil.copy2(signed, args.output)
    print(f'Created {args.output}')

if __name__ == '__main__': main()

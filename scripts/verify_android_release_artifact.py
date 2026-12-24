"""Reject an APK/AAB that contains stale Flutter AOT code from a prior build."""

import argparse
import hashlib
from pathlib import Path
import struct
import sys
import zipfile


def allocated_sections(data):
    """Compare loaded code/data while allowing Android to strip debug sections."""
    if data[:4] != b'\x7fELF' or data[4] not in (1, 2) or data[5] not in (1, 2):
        raise ValueError('Expected a 32-bit or 64-bit ELF library')
    endian = '<' if data[5] == 1 else '>'
    is_64 = data[4] == 2
    header_format = endian + ('HHIQQQIHHHHHH' if is_64 else 'HHIIIIIHHHHHH')
    header = struct.unpack_from(header_format, data, 16)
    offset, entry_size, count, names_index = header[5], header[10], header[11], header[12]
    section_format = endian + ('IIQQQQIIQQ' if is_64 else 'IIIIIIIIII')
    sections = [struct.unpack_from(section_format, data, offset + i * entry_size)
                for i in range(count)]
    if not sections or names_index >= len(sections):
        raise ValueError('ELF section table is unavailable')
    names_header = sections[names_index]
    names = data[names_header[4]:names_header[4] + names_header[5]]
    result = {}
    for section in sections:
        name_offset, kind, flags, _, content_offset, size, *_ = section
        if flags & 2 and kind != 8:  # SHF_ALLOC, excluding zero-filled SHT_NOBITS.
            name = names[name_offset:].split(b'\0', 1)[0].decode('ascii')
            payload = data[content_offset:content_offset + size]
            if len(payload) != size:
                raise ValueError('Truncated ELF section')
            result[name] = hashlib.sha256(payload).digest()
    if '.text' not in result or '.rodata' not in result:
        raise ValueError('Flutter instructions or snapshot data are missing')
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('artifact', type=Path, help='APK or AAB to verify')
    parser.add_argument('--flavor', default='prod')
    parser.add_argument('--mode', choices=('release', 'profile'), default='release')
    args = parser.parse_args()
    frontend = Path(__file__).resolve().parents[1] / 'frontend'
    compiled = (frontend / 'build/app/intermediates/flutter' /
                f'{args.flavor}{args.mode.capitalize()}/jniLibs')
    libraries = sorted(compiled.glob('*/libapp.so'))
    if not libraries:
        parser.error(f'No compiled Flutter {args.mode} libraries found in {compiled}')
    artifact = args.artifact.resolve()
    prefix = 'base/lib' if artifact.suffix == '.aab' else 'lib'
    failures = []
    with zipfile.ZipFile(artifact) as archive:
        for library in libraries:
            abi = library.parent.name
            member = f'{prefix}/{abi}/libapp.so'
            try:
                packaged = archive.read(member)
            except KeyError:
                failures.append(f'{abi}: missing {member}')
                continue
            expected = allocated_sections(library.read_bytes())
            actual = allocated_sections(packaged)
            if actual != expected:
                failures.append(f'{abi}: packaged Flutter code differs from the latest compilation')
            else:
                print(f'{abi}: packaged Flutter code matches the latest compilation')
    if failures:
        print('\n'.join(failures), file=sys.stderr)
        print('Rebuild with fresh Gradle outputs before installing or uploading.', file=sys.stderr)
        return 1
    print(f'Verified {artifact.name}: {len(libraries)} ABI(s).')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())

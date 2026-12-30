"""Validate and package only independently authored deliverables."""
import argparse
import hashlib
import json
import re
from pathlib import Path
import zipfile

root = Path(__file__).parent
addon = root / 'EncounterLab'
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('output', nargs='?', type=Path, default=root.parent / 'outputs')
output = parser.parse_args().output
output.mkdir(parents=True, exist_ok=True)
toc = (addon / 'EncounterLab.toc').read_text(encoding='utf-8-sig')
interfaces = [int(value) for value in re.search(r'^## Interface: (.+)$',toc,re.MULTILINE).group(1).split(',')]
assert interfaces == [120100, 120200], f'Unexpected client list: {interfaces}'
version = re.search(r'^## Version:\s*([0-9A-Za-z.-]+)\s*$', toc, re.MULTILINE).group(1)
assert f'EL.VERSION = "{version}"' in (addon / 'Namespace.lua').read_text(encoding='utf-8-sig')
loaded = [line.strip().replace('\\','/') for line in toc.splitlines() if line.strip() and not line.startswith('#')]
core = ['Namespace.lua','WorldcoreMelee.lua','Locale.lua','Theme.lua','MouseCapture.lua','Persistence.lua','Simulation.lua','Sszorak.lua','Sentinels.lua','TwinFangs.lua','Azhemoth.lua','AzhemothRaid.lua','AzhemothGuide.lua','Rehearsal.lua','SceneAssets.lua','WorldcoreArt.lua','ArenaRoom.lua','ViewMotion.lua','Renderer.lua','TempestRenderer.lua','TwinFangsRenderer.lua','AzhemothRenderer.lua','SentinelsRenderer.lua','SentinelsArena.lua','Input.lua','Interface.lua','TrainingUI.lua','SentinelsUI.lua','TwinFangsUI.lua','AzhemothUI.lua','ArchaedasPuzzle.lua','ArchaedasSync.lua','ArchaedasFight.lua','ArchaedasCoach.lua','ArchaedasScene.lua','ArchaedasUI.lua','KethrezarFight.lua','KethrezarScene.lua','KethrezarUI.lua','EccutusFight.lua','EccutusScene.lua','WorldcoreSoloUI.lua','EccutusUI.lua','VixilathFight.lua','VixilathScene.lua','VixilathUI.lua','GemellusFight.lua','GemellusScene.lua','GemellusUI.lua','OracleFight.lua','OracleScene.lua','OracleUI.lua','XalatathFight.lua','XalatathScene.lua','XalatathUI.lua','WorldcoreCoop.lua','WorldcorePings.lua','WorldcoreCoopUI.lua','WorldcoreLabUI.lua','Bootstrap.lua']
assert [name for name in loaded if not name.startswith('Locales/')] == core
assert len(set(loaded)) == len(loaded)
for index, name in enumerate(loaded):
    if name.startswith('Locales/'):
        assert loaded.index('Locale.lua') < index < loaded.index('Theme.lua'), 'Translations must load after Locale.lua and before consumers'
for name in loaded:
    assert (addon / name).is_file(), f'Missing TOC file: {name}'
textures = ['LavaPool.tga','LavaWave.tga','Basalt.tga','RoundedMask.tga','SentinelsFloor.tga','ArchaedasFloor.tga','ArchaedasCurtain.tga','ArchaedasMetal.tga','ArchaedasRune.tga','ArchaedasVoid.tga','ArchaedasCharge.tga','KethrezarFloor.tga','KethrezarRift.tga','KethrezarOrb.tga','EccutusFloor.tga','EccutusForge.tga','VixilathBridge.tga','GemellusFloor.tga','GemellusStar.tga','OracleFloor.tga','OracleRift.tga','XalatathFloor.tga', *[f'Azhemoth{x}.tga' for x in ('Cave','Fissure','Burn','Bloom','Orb','Veil','Mark','Burst','RoomFloor')]]
visual_atlases = ('KethrezarVoidOrb.tga','GemellusNull.tga','OracleMist.tga','OracleHammer.tga')
textures.extend(visual_atlases)
rooms = ('AzhemothRoomFloor', 'KethrezarFloor', 'EccutusFloor', 'VixilathBridge',
         'GemellusFloor', 'OracleFloor', 'ArchaedasFloor', 'XalatathFloor')
art_sizes = {name+'.tga': (1024, 1024) for name in rooms}
art_sizes.update({'WorldcoreSpire.tga': (1024, 512), 'WorldcoreShadow.tga': (128, 128),
                  'WorldcoreCompany.tga': (512, 128)})
textures.extend(('WorldcoreSpire.tga', 'WorldcoreShadow.tga', 'WorldcoreCompany.tga'))
for name in textures:
    blob = (addon / 'Media' / name).read_bytes()
    assert blob[2] == 2 and blob[16] == 32, f'Expected own 32-bit TGA: {name}'
    if name in art_sizes:
        w, h = art_sizes[name]
        assert blob[:3] == b'\x00\x00\x02' and blob[17] == 40, f'Expected top-origin BGRA: {name}'
        assert int.from_bytes(blob[12:14], 'little') == w and int.from_bytes(blob[14:16], 'little') == h, name
        assert len(blob) == 18 + w*h*4, f'Unexpected texture payload: {name}'
    if name=='EccutusForge.tga':
        assert len(blob)==18+256*256*4, 'Expected one 256px forge face'
    if name=='ArchaedasMetal.tga':
        assert len(blob)==18+512*512*4, 'Expected a 512px metal atlas'
    if name in {'ArchaedasRune.tga','ArchaedasVoid.tga','KethrezarRift.tga','KethrezarOrb.tga','KethrezarVoidOrb.tga','GemellusStar.tga','GemellusNull.tga','OracleRift.tga','OracleMist.tga','OracleHammer.tga'}:
        assert len(blob)==18+128*128*4, 'Expected a 128px telegraph'
    if name=='ArchaedasCharge.tga':
        assert len(blob)==18+256*128*4, 'Expected a 256×128 charge atlas'

def pack(path, files):
    with zipfile.ZipFile(path,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
        for source, arcname in files:
            assert not source.is_symlink()
            z.write(source,arcname)
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None
        assert all(not n.startswith(('/', '\\')) and '..' not in Path(n).parts for n in z.namelist())
    return {'file':path.name,'bytes':path.stat().st_size,'sha256':hashlib.sha256(path.read_bytes()).hexdigest()}

addon_files = [(p, 'EncounterLab/'+p.relative_to(addon).as_posix()) for p in sorted(addon.rglob('*')) if p.is_file()]
allowed = set(loaded) | {'EncounterLab.toc', 'README.md', 'LICENSE', 'Locales/README.md'} | {f'Media/{name}' for name in textures}
actual = {p.relative_to(addon).as_posix() for p, _ in addon_files}
assert actual == allowed, f'Runtime manifest mismatch: extra {actual-allowed}; missing {allowed-actual}'
# Six 512 to 1024 upgrades, two sheets (scenery and co-op) and a shadow.
# Count text independently of checkout line endings on Windows.
media_bytes = sum(p.stat().st_size for p, _ in addon_files if p.suffix == '.tga')
text_bytes = sum(len(p.read_bytes().replace(b'\r\n', b'\n')) for p, _ in addon_files if p.suffix != '.tga')
art_delta = 6 * (1024**2 - 512**2) * 4 + 3 * 18 + (1024*512 + 128**2 + 512*128) * 4
assert media_bytes <= 19616374 + art_delta, f'Unexpected media size: {media_bytes} bytes'
lab_bytes = sum(len((addon / name).read_bytes().replace(b'\r\n', b'\n'))
                for name in ('WorldcoreMelee.lua', 'WorldcoreLabUI.lua'))
bosses = ('Azhemoth','Kethrezar','Eccutus','Vixilath','Gemellus','Oracle','Archaedas','Xalatath')
boss_bytes = sum(len(p.read_bytes().replace(b'\r\n', b'\n')) for p, _ in addon_files
                 if p.suffix == '.lua' and p.stem.startswith(bosses))
art_bytes = len((addon / 'WorldcoreArt.lua').read_bytes().replace(b'\r\n', b'\n'))
assert art_bytes <= 16 * 1024, f'Unexpected Worldcore visual size: {art_bytes} bytes'
shared_bytes = text_bytes - boss_bytes - lab_bytes - art_bytes
# 0.27 carries a bounded action history in the existing position messages.
coop_bytes = sum(len((addon / name).read_bytes().replace(b'\r\n', b'\n'))
                 for name in ('WorldcoreCoop.lua', 'WorldcoreCoopUI.lua', 'WorldcorePings.lua'))
assert coop_bytes <= 57 * 1024, f'Unexpected co-op text size: {coop_bytes} bytes'
assert shared_bytes <= 388 * 1024, f'Unexpected shared text size: {shared_bytes} bytes'
# Includes encounter-specific team reactions and alternate full pulls.
assert boss_bytes <= 682 * 1024, f'Unexpected Worldcore boss size: {boss_bytes} bytes'
assert lab_bytes <= 24 * 1024, f'Unexpected Worldcore lab size: {lab_bytes} bytes'
assert all(not any(part in ('.git', 'work', 'outputs', '__pycache__') for part in p.relative_to(addon).parts) for p, _ in addon_files)
release = output / f'EncounterLab-{version}.zip'
release_report = pack(release,addon_files)
devfiles = [(root.parent / name, name) for name in ['LICENSE', 'README.md', 'CHANGELOG.md', '.gitignore', '.gitattributes', 'docs/encounterlab-icon.png', 'docs/twin-fangs.md', 'docs/azhemoth.md', 'docs/archaedas.md','docs/kethrezar.md','docs/eccutus.md','docs/vixilath.md','docs/gemellus.md','docs/oracle.md','docs/xalatath.md','docs/worldcore-visuals.md', 'docs/worldcore-heroic-audit.md','docs/worldcore-maximum-audit.md', 'docs/worldcore-heroic-rehearsal.md', 'tools/make_icon.py']]
devfiles += [(root.parent / 'docs' / name, 'docs/'+name) for name in (
    'fidelity-azhemoth-kethrezar.md', 'fidelity-eccutus-vixilath.md',
    'fidelity-gemellus-oracle.md', 'fidelity-archaedas-xalatath.md')]
devfiles += [(p, 'work/'+name) for p, name in addon_files]
devfiles += [(root / name,'work/'+name) for name in ['make_media.py','make_worldcore_art.py','make_azhemoth_media.py','make_archaedas_media.py','make_archaedas_fx.py','make_archaedas_charge.py','make_kethrezar_floor.py','make_eccutus_floor.py','make_vixilath_bridge.py','make_gemellus_floor.py','make_oracle_floor.py','make_xalatath_floor.py','make_sentinels_floor.py','sentinels_floor.lua','Build.ps1','Install.ps1','package.py','renderer-tests.lua','STATUS.md']]
devfiles += [(p,'work/tests/'+p.name) for p in sorted((root/'tests').glob('*.lua'))]
source_report = pack(output / f'EncounterLab-{version}-source.zip',devfiles)
(output/'README-EncounterLab.md').write_text((addon/'README.md').read_text(encoding='utf-8-sig'),encoding='utf-8')
(output/'STATUS-EncounterLab.md').write_text((root/'STATUS.md').read_text(encoding='utf-8-sig'),encoding='utf-8')
report = {'version':version,'targetInterfaces':interfaces,'luaFiles':len(loaded),'addonFiles':len(addon_files),'packages':[release_report,source_report], 'liveClientVerified':False}
report.update(mediaBytes=media_bytes, normalizedTextBytes=text_bytes, labTextBytes=lab_bytes,
              worldcoreBossBytes=boss_bytes, worldcoreArtBytes=art_bytes, sharedTextBytes=shared_bytes, coopTextBytes=coop_bytes)
(output/'build-manifest.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print(json.dumps(report,indent=2))

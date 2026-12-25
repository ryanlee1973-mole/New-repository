// 황금 두더지 — Capacitor webDir(www/) 준비 스크립트
// GitHub Pages 는 저장소 루트를 그대로 서빙하므로 루트 정적 파일은 건드리지 않고,
// 안드로이드 앱에 넣을 파일만 www/ 로 복사한다.
//
// 사용법: npm run web:prepare   (또는 npm run android:sync / android:add 가 자동 실행)
import { cpSync, mkdirSync, rmSync, readdirSync, statSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const out = join(root, 'www');

rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });

const files = readdirSync(root).filter((f) => {
  if (f === 'index.html' || f === 'privacy.html' || f === 'terms.html' || f === 'title-bg.jpg') return true;
  if (/^sprite-.*\.png$/.test(f)) return true;   // sprite-mole.png, sprite-cat-walk.png ...
  if (/^mole-mood-.*\.png$/.test(f)) return true; // mole-mood-cheer.png ... (결과·팝업 표정 두더지)
  if (f === 'ov-clear-hero.png' || f === 'shovel-icon.svg') return true; // 클리어 배너 일러스트·삽 아이콘
  if (f === 'event-pet-photo.jpg') return true;   // 로비 진입 이벤트 팝업 사진
  if (/^bgm-.*\.mp3$/.test(f)) return true;      // bgm-lobby.mp3, bgm-phase1.mp3, bgm-phase2.mp3
  return false;
});

for (const f of files) {
  if (statSync(join(root, f)).isFile()) cpSync(join(root, f), join(out, f));
}

console.log(`[prepare-web] ${files.length}개 파일을 www/ 로 복사했습니다: ${files.join(', ')}`);

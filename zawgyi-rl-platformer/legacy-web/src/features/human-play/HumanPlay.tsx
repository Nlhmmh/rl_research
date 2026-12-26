import { useEffect, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { GameCanvas } from '../../modules/game/presentation/GameCanvas';
import { HimavantaEnvironment } from '../../modules/game/domain/environment';
import { LEVEL } from '../../modules/game/domain/level';
import type { AgentSnapshot } from '../../modules/game/domain/types';
import styles from './HumanPlay.module.css';

import { createHumanGame, type Outcome } from './humanGame';
import { humanSnapshot } from '../../modules/game/application/snapshot';

export function HumanPlay({ onBack }: { onBack: () => void }) {
  const { t } = useTranslation();
  const gameRef = useRef<ReturnType<typeof createHumanGame> | null>(null);
  const [paused, setPaused] = useState(false);
  const [outcome, setOutcome] = useState<Outcome>(null);
  const [snapshots, setSnapshots] = useState<AgentSnapshot[]>(() => [
    humanSnapshot(new HimavantaEnvironment(), 0),
  ]);

  useEffect(() => {
    const game = createHumanGame({
      onPause: setPaused,
      onOutcome: setOutcome,
      onSnapshot: setSnapshots,
    });
    gameRef.current = game;
    game.start();
    return () => {
      game.dispose();
      gameRef.current = null;
    };
  }, []);

  function togglePause() {
    gameRef.current?.togglePause();
  }

  function restart() {
    gameRef.current?.restart();
  }

  const x = snapshots[0]?.x ?? LEVEL.spawnX;
  const progress =
    outcome === 'success'
      ? 100
      : Math.max(
          0,
          Math.min(100, Math.round((100 * (x - LEVEL.spawnX)) / (LEVEL.goalX - LEVEL.spawnX))),
        );

  return (
    <main className={`game-screen ${styles.screen}`}>
      <header className="game-header">
        <button className="btn-secondary" onClick={onBack}>
          ← {t('common.back')}
        </button>
        <h2>{t('menu.play')}</h2>
      </header>
      <section className={`stage ${styles.panel}`}>
        <div className={styles.toolbar}>
          <label className={styles.progress}>
            <span>
              {t('game.progress')} <strong>{progress}%</strong>
            </span>
            <progress max={100} value={progress} />
          </label>
          <div className={styles.actions}>
            <button className="btn-secondary" onClick={togglePause} disabled={outcome !== null}>
              {paused ? t('common.resume') : t('common.pause')}
            </button>
            <button className={outcome ? 'btn-primary' : 'btn-secondary'} onClick={restart}>
              {t(outcome ? 'game.playAgain' : 'common.restart')}
            </button>
          </div>
        </div>
        <GameCanvas snapshots={snapshots} cameraMode="follow" victoryAudio />
        <footer className={styles.footer}>
          <p className={styles.hint}>{t('game.controls')}</p>
          <p className={`round-result ${outcome ?? ''}`} role="status">
            {outcome
              ? t(outcome === 'success' ? 'game.success' : 'game.failed')
              : paused
                ? t('game.paused')
                : ''}
          </p>
        </footer>
      </section>
    </main>
  );
}

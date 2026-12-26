// Resolve extensionless TypeScript imports exactly as in the legacy bridge.
import { createRequire, registerHooks } from "node:module";
const root = new URL("../../legacy-web/src/modules/", import.meta.url).href;
registerHooks({
  resolve(name, context, next) {
    return next(
      name.startsWith(".") && context.parentURL?.startsWith(root)
        ? name + ".ts"
        : name,
      context,
    );
  },
});
const { HimavantaEnvironment } = await import(
  root + "game/domain/environment.ts"
);
const { observe } = await import(
  root + "reinforcement-learning/domain/policies/observation.ts"
);
const { qStateKey } = await import(
  root +
    "reinforcement-learning/infrastructure/algorithms/q-learning/observation-q.ts"
);
let input = "";
for await (const chunk of process.stdin) input += chunk;
const { actions, legacy } = JSON.parse(input);
const env = new HimavantaEnvironment();
let choose;
if (legacy?.policy) {
  const { QLearningAgent } = await import(
    root +
      "reinforcement-learning/infrastructure/algorithms/q-learning/QLearningAgent.ts"
  );
  const q = new QLearningAgent();
  q.load(legacy.policy);
  choose = (state) => q.act(qStateKey(state), false);
} else if (legacy?.model) {
  const tf = createRequire(root + "index.js")("@tensorflow/tfjs");
  await tf.setBackend("cpu");
  const model = legacy.model;
  model.weightData = Uint8Array.from(
    Buffer.from(model.weightData.$arrayBuffer, "base64"),
  ).buffer;
  const net = await tf.loadLayersModel(tf.io.fromMemory(model));
  choose = (state) =>
    tf.tidy(
      () =>
        net
          .predict(tf.tensor2d([observe(state)]))
          .argMax(1)
          .dataSync()[0],
    );
}
for (const action of actions) {
  if (choose && action !== null && choose(env.getState()) !== action) {
    throw new Error(
      "Legacy greedy action differs at step " + env.getState().steps,
    );
  }
  const { state, reward } =
    action === null ? { state: env.reset(), reward: 0 } : env.step(action);
  console.log(
    JSON.stringify({
      ...state,
      reward,
      obs: observe(state),
      key: qStateKey(state),
    }),
  );
}

// A short, untimed sample. Nothing is sent or persisted.
const worlds = [
  {
    name: "地球", // 00018
    question: "地表にふき出したマグマを何といいますか。",
    choices: ["火山ガス", "溶岩"], correct: 1,
    explanation: "地下ではマグマでも、地表に出ると溶岩とよばれます。"
  },
  {
    name: "宇宙", // 00960
    question: "太陽系の惑星のうち、地球より内側を公転しているものはどれですか。",
    choices: ["金星", "火星"], correct: 0,
    explanation: "太陽に近い順に水星・金星・地球・火星です。水星と金星が地球の内側を回る内惑星です。"
  },
  {
    name: "深海", // 00998
    question: "水圧は、どの向きからはたらきますか。",
    choices: ["上からだけ", "あらゆる向き"], correct: 1,
    explanation: "水中の物体には、上下左右などあらゆる向きから水圧がはたらきます。"
  }
];

const dialog = document.querySelector("dialog");
const scene = dialog.querySelector(".scene");
const counter = dialog.querySelector("#counter");
const title = dialog.querySelector("h2");
const promptText = dialog.querySelector("#prompt");
const answers = dialog.querySelector("#answers");
const feedback = dialog.querySelector("#feedback");
const next = dialog.querySelector("#next");
let order, index, missed, reviewing;

function showQuestion() {
  const id = order[index];
  const world = worlds[id];
  scene.dataset.world = id;
  scene.classList.remove("solved");
  counter.textContent = (reviewing ? "解き直し " : "３問チャレンジ ") + (index + 1) + " / " + order.length;
  title.textContent = world.name + "ステージ";
  promptText.textContent = world.question;
  next.hidden = true;
  answers.replaceChildren();
  feedback.replaceChildren();
  world.choices.forEach((choice, i) => {
    const button = document.createElement("button");
    button.textContent = choice;
    button.addEventListener("click", () => answer(id, i));
    answers.append(button);
  });
  dialog.scrollTop = 0;
  title.focus({preventScroll: true});
}

function answer(id, selected) {
  const world = worlds[id];
  const correct = selected === world.correct;
  if (!correct) missed.push(id);
  scene.classList.toggle("solved", correct);
  for (const [i, button] of Array.from(answers.children).entries()) {
    button.disabled = true;
    if (i === world.correct) {
      button.className = "yes";
      button.textContent = "○ " + world.choices[i];
    } else if (!correct) {
      button.className = "no";
      button.textContent = "× " + world.choices[i];
    }
  }
  const headline = document.createElement("strong");
  headline.textContent = correct ? (reviewing ? "解き直し成功！" : "正解！") : "正解は「" + world.choices[world.correct] + "」";
  feedback.append(headline, world.explanation);
  next.textContent = index + 1 < order.length ? "次の問題へ" : "結果を見る";
  next.hidden = false;
  next.focus();
}

function finish() {
  const score = order.length - missed.length;
  counter.textContent = reviewing ? "解き直しの結果" : "３問チャレンジの結果";
  title.textContent = order.length + "問中 " + score + "問正解";
  scene.classList.toggle("solved", missed.length === 0);
  answers.replaceChildren();
  feedback.replaceChildren();
  promptText.textContent = missed.length ? "今回のポイント" : "全問正解！ よくできました。";
  for (const id of missed) {
    const point = document.createElement("p");
    point.textContent = "【" + worlds[id].name + "】" + worlds[id].explanation;
    feedback.append(point);
  }
  next.textContent = missed.length && !reviewing ? "まちがえた問題を解き直す" : "体験を終える";
  dialog.scrollTop = 0;
  title.focus({preventScroll: true});
}

next.addEventListener("click", () => {
  if (index === order.length) {
    if (!missed.length || reviewing) return dialog.close();
    reviewing = true;
    order = missed;
    missed = [];
    index = 0;
  } else {
    index++;
  }
  if (index < order.length) showQuestion();
  else finish();
});

dialog.querySelector(".close").addEventListener("click", () => dialog.close());
document.querySelectorAll("[data-start]").forEach(button => {
  button.addEventListener("click", () => {
    order = worlds.map((_, i) => (Number(button.dataset.start) + i) % worlds.length);
    missed = [];
    index = 0;
    reviewing = false;
    dialog.showModal();
    showQuestion();
  });
});

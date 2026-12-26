const count = document.querySelector("#num_of_questions");
if (count) {
  const presets = document.querySelectorAll("[data-count]");
  function refresh() {
    presets.forEach(button => button.setAttribute("aria-pressed", button.dataset.count === count.value));
  }
  presets.forEach(button => button.onclick = () => {
    count.value = button.dataset.count;
    refresh();
  });
  document.querySelectorAll("[data-step]").forEach(button => button.onclick = () => {
    count.stepUp(Number(button.dataset.step));
    refresh();
  });
  count.addEventListener("input", refresh);
  refresh();
}
document.addEventListener("submit", event => {
  const prompt = event.submitter?.dataset.confirm;
  if (prompt && !window.confirm(prompt)) event.preventDefault();
});

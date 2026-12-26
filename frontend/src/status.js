export default function getStatus(state, teamsCount, maxTeams, registrationDeadline) {
  if (state === 1) return { text: "Идёт турнир", className: "active" };
  if (state === 2) return { text: "Завершён", className: "finished" };
  if (state === 3) return { text: "Отменён", className: "cancelled" };
  if (teamsCount === maxTeams) return { text: "Ожидает старта", className: "active" };
  if (Date.now() < registrationDeadline * 1000) return { text: "Идёт регистрация", className: "registration" };
  return { text: "Регистрация закрыта, не набрано команд", className: "cancelled" };
}
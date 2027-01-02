// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

function appPageLoadingEl() {
  return document.getElementById("app-page-loading")
}

function showAppPageLoading() {
  document.documentElement.classList.add("app-loading")
  const el = appPageLoadingEl()
  if (!el) return
  el.classList.remove("opacity-0", "pointer-events-none")
  el.classList.add("opacity-100")
  el.setAttribute("aria-hidden", "false")
}

function hideAppPageLoading() {
  document.documentElement.classList.remove("app-loading")
  const el = appPageLoadingEl()
  if (!el) return
  el.classList.add("opacity-0", "pointer-events-none")
  el.classList.remove("opacity-100")
  el.setAttribute("aria-hidden", "true")
}

// Para controllers Stimulus que fazem fetch próprio (ex.: PDF de recibos) usarem o mesmo "Carregando…".
window.appPageLoading = { show: showAppPageLoading, hide: hideAppPageLoading }

// Busca/filtro que só atualiza um turbo-frame (GET com data-turbo-frame): não cobre a tela
// com o "Carregando…" (ele piscava a cada pausa na digitação). O frame esmaece via CSS (turbo-frame[busy]).
let envioSoDoFrame = false

function envioAtualizaSoFrame(event) {
  const form = event.target
  if (!(form instanceof HTMLFormElement)) return false
  const metodo = (event.detail?.formSubmission?.method || form.method || "get").toString().toLowerCase()
  const frame = event.detail?.formSubmission?.submitter?.dataset?.turboFrame || form.dataset.turboFrame
  return metodo === "get" && Boolean(frame) && frame !== "_top"
}

document.addEventListener("turbo:before-visit", () => { if (!envioSoDoFrame) showAppPageLoading() })
document.addEventListener("turbo:load", () => { envioSoDoFrame = false; hideAppPageLoading() })
document.addEventListener("turbo:fetch-request-error", () => { envioSoDoFrame = false; hideAppPageLoading() })
document.addEventListener("turbo:submit-start", (event) => {
  envioSoDoFrame = envioAtualizaSoFrame(event)
  if (!envioSoDoFrame) showAppPageLoading()
})
document.addEventListener("turbo:submit-end", hideAppPageLoading)
// Adiado: se o Turbo registrar a URL no histórico (turbo-action "advance") logo após o frame-load,
// essa visita ainda conta como parte da busca e não mostra o overlay.
document.addEventListener("turbo:frame-load", () => { setTimeout(() => { envioSoDoFrame = false }, 0) })

// Formulários sem Turbo (ex.: geração de cartaz, que demora) também mostram o "Carregando…".
// Opt-in: data-carregando no <form>. O overlay some ao carregar a próxima página (redirect) ou ao voltar (pageshow).
document.addEventListener("submit", (event) => {
  const form = event.target
  if (form instanceof HTMLFormElement && form.hasAttribute("data-carregando") && !event.defaultPrevented) showAppPageLoading()
})

// Garante que nenhum overlay (carregando, modal, drawer) fique "preso" na tela
// depois de salvar/redirecionar ou ao voltar por cache/histórico.
function resetOverlays() {
  hideAppPageLoading()
  document.body.classList.remove("overflow-hidden")

  const backdrop = document.getElementById("evento-modal-backdrop")
  if (backdrop) {
    backdrop.classList.add("hidden")
    backdrop.classList.remove("flex")
  }
  document.querySelectorAll("[data-drawer-target=overlay]").forEach((el) => {
    el.classList.add("invisible", "opacity-0", "pointer-events-none")
    el.classList.remove("visible", "opacity-100", "pointer-events-auto")
  })
  document.querySelectorAll("[data-drawer-target=panel]").forEach((el) => el.classList.add("translate-x-full"))
}

// Rede de segurança: se o servidor responder vazio (timeout/502/worker reiniciando), o Turbo
// trocaria o <body> por nada e deixaria a tela em branco. Nesse caso refazemos a navegação
// de verdade (1 tentativa a cada 15s para não entrar em loop).
function respostaVazia(body) {
  if (!body) return true
  const texto = (body.textContent || "").trim()
  return texto.length === 0 && body.querySelectorAll("img, svg, input, table, canvas").length === 0
}

function recarregarUmaVez(url) {
  const chave = "turbo-blank-retry"
  const ultimo = Number(sessionStorage.getItem(chave) || 0)
  if (Date.now() - ultimo < 15000) return false
  sessionStorage.setItem(chave, String(Date.now()))
  window.location.assign(url || window.location.href)
  return true
}

document.addEventListener("turbo:before-render", (event) => {
  if (respostaVazia(event.detail.newBody)) {
    if (recarregarUmaVez(window.location.href)) event.preventDefault()
  }
})

document.addEventListener("turbo:before-fetch-response", (event) => {
  const resp = event.detail.fetchResponse
  if (resp && resp.statusCode >= 500) {
    resp.responseText.then((txt) => {
      // Em envio de formulário o endereço da resposta só aceita POST/PATCH: abri-lo de novo
      // daria 404 e esconderia o erro original. Nesse caso recarrega a página atual.
      const destino = event.target instanceof HTMLFormElement ? window.location.href : resp.location?.href
      if (!txt || txt.trim().length === 0) recarregarUmaVez(destino)
    })
  }
})

document.addEventListener("turbo:before-cache", () => {
  resetOverlays()
  const frame = document.getElementById("evento_modal")
  if (frame) frame.innerHTML = ""
})
document.addEventListener("turbo:render", resetOverlays)
document.addEventListener("turbo:load", resetOverlays)
window.addEventListener("pageshow", resetOverlays)

import { Controller } from "@hotwired/stimulus"

// Rola até o bloco de erros após re-render do formulário (ex.: validação falhou no fim da página)
// e leva o foco para ele, para o leitor de tela anunciar o resumo.
export default class extends Controller {
  get comportamento() {
    return window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth"
  }

  connect() {
    requestAnimationFrame(() => {
      this.element.scrollIntoView({ behavior: this.comportamento, block: "center" })
      this.element.focus({ preventScroll: true })
    })
  }

  // Item do resumo: leva o foco ao campo com problema (o link sozinho só rola a página).
  irParaCampo(event) {
    const id = event.currentTarget.getAttribute("href")?.replace(/^#/, "")
    const campo = id && document.getElementById(id)
    if (!campo) return

    event.preventDefault()
    campo.scrollIntoView({ behavior: this.comportamento, block: "center" })
    campo.focus({ preventScroll: true })
  }
}

import { Controller } from "@hotwired/stimulus"

// Painel lateral (drawer) com comportamento de diálogo acessível:
// - fechado, fica inerte (fora do Tab e do leitor de tela);
// - ao abrir, leva o foco para dentro, prende o Tab e fecha com Esc;
// - ao fechar, devolve o foco a quem abriu.
// Target opcional "trigger": botões que abrem o painel (recebem aria-expanded).
const FOCAVEIS = [
  "a[href]", "button:not([disabled])", "input:not([disabled]):not([type=hidden])",
  "select:not([disabled])", "textarea:not([disabled])", "[tabindex]:not([tabindex='-1'])"
].join(",")

export default class extends Controller {
  static targets = ["panel", "overlay", "trigger"]

  connect() {
    this.onKeydown = this.onKeydown.bind(this)
    if (this.hasPanelTarget && !this.isOpen) this.panelTarget.inert = true
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKeydown)
  }

  get isOpen() {
    return this.hasPanelTarget && !this.panelTarget.classList.contains("translate-x-full")
  }

  open() {
    const jaAberto = this.isOpen
    if (!jaAberto) this.opener = document.activeElement
    if (this.hasPanelTarget) {
      this.panelTarget.classList.remove("translate-x-full")
      this.panelTarget.inert = false
    }
    if (this.hasOverlayTarget) {
      this.overlayTarget.classList.remove("invisible", "opacity-0", "pointer-events-none")
      this.overlayTarget.classList.add("visible", "opacity-100", "pointer-events-auto")
    }
    document.body.classList.add("overflow-hidden")
    this.setExpanded(true)
    document.addEventListener("keydown", this.onKeydown)
    if (!jaAberto) this.focusFirst()
  }

  close() {
    const estavaAberto = this.isOpen
    if (this.hasPanelTarget) {
      this.panelTarget.classList.add("translate-x-full")
      this.panelTarget.inert = true
    }
    if (this.hasOverlayTarget) {
      this.overlayTarget.classList.add("invisible", "opacity-0", "pointer-events-none")
      this.overlayTarget.classList.remove("visible", "opacity-100", "pointer-events-auto")
    }
    document.body.classList.remove("overflow-hidden")
    this.setExpanded(false)
    document.removeEventListener("keydown", this.onKeydown)
    if (estavaAberto && this.opener?.isConnected) this.opener.focus()
    this.opener = null
  }

  toggle() {
    this.isOpen ? this.close() : this.open()
  }

  closeOverlay(event) {
    if (event.target === this.overlayTarget) this.close()
  }

  // --- privados ---

  onKeydown(event) {
    if (!this.isOpen) return
    if (event.key === "Escape") {
      event.preventDefault()
      this.close()
    } else if (event.key === "Tab") {
      this.trapTab(event)
    }
  }

  trapTab(event) {
    const itens = this.focusables()
    if (itens.length === 0) return
    const primeiro = itens[0]
    const ultimo = itens[itens.length - 1]
    const dentro = this.panelTarget.contains(document.activeElement)
    if (event.shiftKey && (document.activeElement === primeiro || !dentro)) {
      event.preventDefault()
      ultimo.focus()
    } else if (!event.shiftKey && (document.activeElement === ultimo || !dentro)) {
      event.preventDefault()
      primeiro.focus()
    }
  }

  focusables() {
    if (!this.hasPanelTarget) return []
    return [...this.panelTarget.querySelectorAll(FOCAVEIS)].filter((el) => el.offsetParent !== null || el === document.activeElement)
  }

  // Foca o primeiro campo do painel (ou, se não houver, o primeiro item focável).
  focusFirst() {
    if (!this.hasPanelTarget) return
    const campo = this.panelTarget.querySelector("input:not([type=hidden]), select, textarea")
    const alvo = campo || this.focusables()[0]
    if (alvo) requestAnimationFrame(() => alvo.focus({ preventScroll: true }))
  }

  setExpanded(valor) {
    this.triggerTargets.forEach((el) => el.setAttribute("aria-expanded", String(valor)))
  }
}

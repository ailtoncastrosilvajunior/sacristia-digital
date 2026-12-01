import { Controller } from "@hotwired/stimulus"

// Compartilha o PNG do cartaz pela Web Share API (celular → WhatsApp) e cuida da legenda.
// Sem Web Share (desktop), sobram "Baixar PNG" e "Copiar legenda".
export default class extends Controller {
  static targets = ["compartilhar", "aviso"]
  static values = { url: String, nome: String, legenda: String }

  connect() {
    this.arquivo = null
    if (!navigator.share) return

    // Baixa o PNG antes do toque: o share precisa começar logo após o gesto do usuário.
    fetch(this.urlValue, { credentials: "same-origin" })
      .then((r) => (r.ok ? r.blob() : Promise.reject(new Error(`HTTP ${r.status}`))))
      .then((blob) => {
        const arquivo = new File([blob], this.nomeValue, { type: "image/png" })
        if (navigator.canShare?.({ files: [arquivo] })) {
          this.arquivo = arquivo
          if (this.hasCompartilharTarget) this.compartilharTarget.hidden = false
        }
      })
      .catch(() => {})
  }

  async compartilhar() {
    if (!this.arquivo) return
    // Alguns apps descartam o texto quando vai junto com arquivo: a legenda também vai para a área de transferência.
    const copiada = await this.copiarTexto()
    try {
      await navigator.share({ files: [this.arquivo], text: this.legendaValue })
      this.avisar(copiada ? "Legenda copiada. Cole na conversa se ela não aparecer." : "")
    } catch (e) {
      if (e.name !== "AbortError") this.avisar("Não foi possível abrir o compartilhamento. Use Baixar PNG.")
    }
  }

  async copiarLegenda() {
    this.avisar((await this.copiarTexto()) ? "Legenda copiada." : "Não foi possível copiar a legenda.")
  }

  async copiarTexto() {
    try {
      await navigator.clipboard.writeText(this.legendaValue)
      return true
    } catch (e) {
      return false
    }
  }

  avisar(msg) {
    if (!this.hasAvisoTarget) return
    this.avisoTarget.textContent = msg
    clearTimeout(this.timer)
    if (msg) this.timer = setTimeout(() => (this.avisoTarget.textContent = ""), 6000)
  }
}

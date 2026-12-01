import { Controller } from "@hotwired/stimulus"

// Acompanha a busca de liturgia do mês: enquanto ela roda, busca a própria página e troca
// só o conteúdo deste bloco, sem recarregar a tela nem perder a rolagem da lista.
export default class extends Controller {
  static targets = ["lista"]
  static values = { ativo: Boolean, intervalo: { type: Number, default: 3000 } }

  connect() {
    if (this.ativoValue) this.agendar()
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  agendar() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.atualizar(), this.intervaloValue)
  }

  async atualizar() {
    try {
      const resposta = await fetch(window.location.href, { headers: { Accept: "text/html" }, cache: "no-store" })
      if (!resposta.ok) throw new Error(`HTTP ${resposta.status}`)

      const pagina = new DOMParser().parseFromString(await resposta.text(), "text/html")
      const novo = pagina.getElementById(this.element.id)
      // Sem o bloco (ex.: sessão expirada), para de consultar.
      if (!novo || !this.element.isConnected) return

      const rolagem = this.hasListaTarget ? this.listaTarget.scrollTop : 0
      this.element.innerHTML = novo.innerHTML
      if (this.hasListaTarget) this.listaTarget.scrollTop = rolagem

      this.ativoValue = novo.dataset.liturgiaProgressoAtivoValue === "true"
    } catch (erro) {
      console.warn("[Liturgia] Falha ao atualizar o andamento:", erro)
    }
    if (this.ativoValue && this.element.isConnected) this.agendar()
  }
}

import { Controller } from "@hotwired/stimulus"

// Formulário de evento da escala:
// - mostra o dia da semana ao lado da data;
// - compatibiliza o celebrante com "Espórtula — pagamento" conforme a forma de recebimento do sacerdote:
//   por missa  => Imediato, destinatário Sacerdote (o celebrante), sem instituição;
//   demais     => Acumulado, destinatário Instituição (obrigatória; seleciona sozinha se houver só uma).
// Trocar o modo manualmente aplica as mesmas regras. Ao abrir um evento existente nada é alterado.
export default class extends Controller {
  static targets = ["data", "diaSemana", "celebrante", "modo", "tipo", "sacerdote", "instituicao"]
  static values = { formas: Object }

  connect() {
    this.atualizarDiaSemana()
    this.atualizarObrigatoriedade()
  }

  atualizarDiaSemana() {
    if (!this.hasDiaSemanaTarget) return
    const valor = this.hasDataTarget ? this.dataTarget.value : ""
    if (!valor) { this.diaSemanaTarget.textContent = ""; return }
    const [a, m, d] = valor.split("-").map(Number)
    const nome = new Date(a, m - 1, d).toLocaleDateString("pt-BR", { weekday: "long" })
    this.diaSemanaTarget.textContent = nome.charAt(0).toUpperCase() + nome.slice(1)
  }

  // O campo hidden do celebrante é atualizado pelo escalar-ministros, que dispara "change".
  celebranteMudou(event) {
    if (event.target !== this.celebranteTarget) return
    const id = this.celebranteTarget.value
    if (!id || id === "none") return
    const forma = this.formasValue[id]
    this.aplicar(forma === "por_missa" ? "imediato" : "acumulado")
  }

  modoMudou() {
    this.aplicar(this.modoTarget.value)
  }

  tipoMudou() {
    this.atualizarObrigatoriedade()
    if (this.tipoTarget.value === "instituicao") this.selecionarInstituicaoUnica()
  }

  aplicar(modo) {
    if (this.modoTarget.disabled) return // espórtula já paga: pagamento travado
    this.modoTarget.value = modo
    if (modo === "imediato") {
      this.tipoTarget.value = "sacerdote"
      const id = this.celebranteTarget.value
      this.sacerdoteTarget.value = id && id !== "none" ? id : ""
      this.instituicaoTarget.value = ""
    } else {
      this.tipoTarget.value = "instituicao"
      this.sacerdoteTarget.value = ""
      this.selecionarInstituicaoUnica()
    }
    this.atualizarObrigatoriedade()
  }

  selecionarInstituicaoUnica() {
    const opcoes = Array.from(this.instituicaoTarget.options).filter((o) => o.value)
    if (opcoes.length === 1 && !this.instituicaoTarget.value) this.instituicaoTarget.value = opcoes[0].value
  }

  atualizarObrigatoriedade() {
    this.instituicaoTarget.required = this.tipoTarget.value === "instituicao"
  }
}

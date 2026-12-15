package com.daniel.smartcompre

import android.app.Activity
import android.content.Intent
import android.net.ConnectivityManager
import android.net.Network
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID
import java.util.concurrent.Executors
import java.util.zip.ZipEntry
import java.util.zip.ZipFile
import java.util.zip.ZipOutputStream

class MainActivity : FlutterActivity() {
    private companion object {
        const val CANAL = "smartcompre/relatos_ocr"
        const val EXPORTAR = 601
        const val ESCOLHER_PASTA = 602
        const val PERFIL = "relatos_ocr"
        const val PASTA = "pasta_exportacao"
        const val GRAVAR = Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        val executor = Executors.newSingleThreadExecutor()
        val idLocal = Regex("[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}")
    }

    private val pastaLocal get() = File(noBackupFilesDir, PERFIL)
    private val preferencias get() = getSharedPreferences(PERFIL, MODE_PRIVATE)
    private var solicitacao: MethodChannel.Result? = null
    private var monitorRede: ConnectivityManager.NetworkCallback? = null
    private val conectividade get() = requireNotNull(getSystemService(ConnectivityManager::class.java))

    private var locais: MethodChannel? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == Intent.ACTION_SEND) locais?.invokeMethod("recebido", null)
    }

    private fun consumirLocal(): String? {
        val recebido = intent ?: return null
        if (recebido.action != Intent.ACTION_SEND || recebido.type != "text/plain") return null
        val texto = recebido.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()?.trim()
        recebido.removeExtra(Intent.EXTRA_TEXT)
        return texto?.takeIf { it.isNotEmpty() && it.length <= 8192 }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        locais = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smartcompre/estabelecimentos")
        locais?.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumir" -> result.success(consumirLocal())
                "abrir" -> {
                    val url = Uri.parse(call.arguments as? String ?: "")
                    val permitido = url.scheme == "https" && url.host in setOf(
                        "maps.app.goo.gl", "goo.gl", "maps.google.com", "maps.google.com.br",
                        "google.com", "google.com.br", "www.google.com", "www.google.com.br"
                    )
                    result.success(permitido && runCatching {
                        startActivity(Intent(Intent.ACTION_VIEW, url))
                        true
                    }.getOrDefault(false))
                }
                else -> result.notImplemented()
            }
        }
        val canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CANAL)
        canal.setMethodCallHandler { chamada, resposta ->
                when (chamada.method) {
                    "salvar" -> {
                        val dados = chamada.argument<Map<*, *>>("relato")
                        val recorte = chamada.argument<ByteArray>("recorte")
                        if (dados == null) {
                            resposta.error("RELATO_INVALIDO", "Dados do relato ausentes.", null)
                        } else {
                            val enviar = chamada.argument<Boolean>("enviarEquipe") == true
                            executar(resposta) { salvar(dados, recorte, enviar) }
                        }
                    }
                    "exportar" -> {
                        if (arquivos().isEmpty()) resposta.success("vazio")
                        else seletor(resposta, EXPORTAR, Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/zip"
                            putExtra(Intent.EXTRA_TITLE, "SmartCompre - Erros OCR-${UUID.randomUUID()}.zip")
                        })
                    }
                    "pastaVinculada" -> resposta.success(pastaVinculada() != null)
                    "vincularPasta" -> seletor(resposta, ESCOLHER_PASTA,
                        Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                            addFlags(GRAVAR or Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                        })
                    "desvincularPasta" -> executar(resposta) {
                        val anterior = pastaVinculada()
                        check(preferencias.edit().remove(PASTA).commit())
                        if (anterior != null) liberarPasta(anterior)
                        true
                    }
                    "enfileirarAnteriores" -> executar(resposta) {
                        arquivos().count { enfileirar(it.nameWithoutExtension) }
                    }
                    "pendentes" -> executar(resposta) {
                        arquivos().map { it.nameWithoutExtension }
                            .filter { pendente(it).isFile && !enviado(it).exists() }
                    }
                    "lerPendente" -> executar(resposta) {
                        lerPendente(validarId(chamada.argument<String>("idLocal")))
                    }
                    "confirmarEnvio" -> executar(resposta) {
                        val id = validarId(chamada.argument<String>("idLocal"))
                        check(chamada.argument<String>("id") == idEnvio(id))
                        check(enviado(id).isFile || pendente(id).renameTo(enviado(id)))
                        true
                    }
                    else -> resposta.notImplemented()
                }
            }
        val monitor = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                runOnUiThread {
                    if (monitorRede === this) canal.invokeMethod("redeDisponivel", null)
                }
            }
        }
        if (runCatching { conectividade.registerDefaultNetworkCallback(monitor) }.isSuccess) {
            monitorRede = monitor
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        locais?.setMethodCallHandler(null)
        locais = null
        monitorRede?.let { runCatching { conectividade.unregisterNetworkCallback(it) } }
        monitorRede = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun executar(resposta: MethodChannel.Result, tarefa: () -> Any) {
        executor.execute {
            try {
                val resultado = tarefa()
                runOnUiThread { resposta.success(resultado) }
            } catch (_: Exception) {
                runOnUiThread { resposta.error("RELATOS_OCR", "Não foi possível concluir a operação.", null) }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun seletor(resposta: MethodChannel.Result, codigo: Int, intent: Intent) {
        if (solicitacao != null) {
            resposta.error("SELETOR_OCUPADO", "Já há um seletor de documentos aberto.", null)
            return
        }
        solicitacao = resposta
        try {
            startActivityForResult(intent, codigo)
        } catch (_: Exception) {
            solicitacao = null
            resposta.error("SELETOR_INDISPONIVEL", "Seletor de documentos indisponível.", null)
        }
    }

    @Deprecated("Resultado do seletor Android no FlutterActivity")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != EXPORTAR && requestCode != ESCOLHER_PASTA) return
        val resposta = solicitacao ?: return
        solicitacao = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            resposta.success("cancelado")
            return
        }
        executar(resposta) {
            if (requestCode == ESCOLHER_PASTA) {
                vincularPasta(uri)
                "vinculado"
            } else {
                exportar(uri)
                "exportado"
            }
        }
    }

    private fun pastaVinculada(): Uri? = preferencias.getString(PASTA, null)?.let(Uri::parse)

    private fun vincularPasta(uri: Uri) {
        val anterior = pastaVinculada()
        contentResolver.takePersistableUriPermission(uri, GRAVAR)
        try {
            val raiz = DocumentsContract.buildDocumentUriUsingTree(uri, DocumentsContract.getTreeDocumentId(uri))
            val aceitaCriacao = contentResolver.query(
                raiz, arrayOf(DocumentsContract.Document.COLUMN_FLAGS), null, null, null
            )?.use { it.moveToFirst() && (it.getInt(0) and DocumentsContract.Document.FLAG_DIR_SUPPORTS_CREATE) != 0 }
            check(aceitaCriacao == true)
            check(preferencias.edit().putString(PASTA, uri.toString()).commit())
        } catch (erro: Exception) {
            if (uri != anterior) liberarPasta(uri)
            throw erro
        }
        if (anterior != null && anterior != uri) liberarPasta(anterior)
    }

    private fun liberarPasta(uri: Uri) {
        runCatching { contentResolver.releasePersistableUriPermission(uri, GRAVAR) }
    }

    private fun arquivos(): List<File> =
        pastaLocal.listFiles { arquivo -> arquivo.isFile && arquivo.extension == "zip" }
            ?.sortedBy { it.lastModified() } ?: emptyList()

    private fun validarId(id: String?): String =
        requireNotNull(id?.takeIf { idLocal.matches(it) })

    private fun pendente(id: String) = File(pastaLocal, "$id.pendente")
    private fun enviado(id: String) = File(pastaLocal, "$id.enviado")

    private fun enfileirar(id: String): Boolean =
        idLocal.matches(id) && !enviado(id).exists() && pendente(id).createNewFile()

    private fun idEnvio(id: String): String =
        MessageDigest.getInstance("SHA-256").digest(id.toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(Locale.ROOT, it.toInt() and 255) }

    private fun lerPendente(id: String): Map<String, Any> {
        check(pendente(id).isFile && !enviado(id).exists())
        return ZipFile(File(pastaLocal, "$id.zip")).use { zip ->
            val metadados = zip.getEntry("$id/relato.json") ?: error("Relato ausente.")
            check(metadados.size in 1L..3_000_000L)
            val original = zip.getInputStream(metadados)
                .bufferedReader(Charsets.UTF_8).use { it.readText() }
            val recorte = zip.getEntry("$id/recorte.jpg")
                ?.takeIf { it.size in 1L..12_000_000L }
            mutableMapOf<String, Any>("id" to idEnvio(id), "original" to original).apply {
                if (recorte != null) {
                    put("recorte", zip.getInputStream(recorte).use { it.readBytes() })
                }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun salvar(dados: Map<*, *>, recorte: ByteArray?, enviar: Boolean): Map<String, Any> {
        val id = UUID.randomUUID().toString()
        val pacote = packageManager.getPackageInfo(packageName, 0)
        val metadados = JSONObject().apply {
            put("id", id)
            put("dataHora", SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSSXXX", Locale.ROOT).format(Date()))
            put("versaoApp", pacote.versionName)
            put("codigoVersao", pacote.versionCode)
            put("android", JSONObject().put("versao", Build.VERSION.RELEASE).put("modelo", Build.MODEL))
            put("diagnostico", JSONObject(dados))
            put("incluiRecorte", recorte != null)
        }
        check(pastaLocal.isDirectory || pastaLocal.mkdirs())
        val definitivo = File(pastaLocal, "$id.zip")
        val temporario = File.createTempFile("relato-", ".tmp", pastaLocal)
        try {
            ZipOutputStream(temporario.outputStream().buffered()).use { zip ->
                zip.putNextEntry(ZipEntry("$id/relato.json"))
                zip.write(metadados.toString().toByteArray(Charsets.UTF_8))
                zip.closeEntry()
                if (recorte != null) {
                    zip.putNextEntry(ZipEntry("$id/recorte.jpg"))
                    zip.write(recorte)
                    zip.closeEntry()
                }
            }
            if (enviar) check(enfileirar(id))
            check(!definitivo.exists() && temporario.renameTo(definitivo))
        } finally {
            temporario.delete()
            if (enviar && !definitivo.exists()) pendente(id).delete()
        }
        val pasta = pastaVinculada()
        val automatico = when {
            pasta == null -> "desligado"
            runCatching { exportarNovo(pasta, definitivo) }.isSuccess -> "exportado"
            else -> "falhou"
        }
        return mapOf("id" to id, "automatico" to automatico)
    }

    private fun exportarNovo(pasta: Uri, original: File) {
        val raiz = DocumentsContract.buildDocumentUriUsingTree(pasta, DocumentsContract.getTreeDocumentId(pasta))
        val novo = DocumentsContract.createDocument(
            contentResolver, raiz, "application/zip", "SmartCompre-${original.name}"
        ) ?: error("O provedor não criou o documento.")
        copiarParaNovoDocumento(novo, original)
    }

    private fun copiarParaNovoDocumento(destino: Uri, zip: File) {
        try {
            val saida = contentResolver.openOutputStream(destino, "w") ?: error("Documento indisponível.")
            saida.use { arquivo -> zip.inputStream().use { it.copyTo(arquivo) } }
        } catch (erro: Exception) {
            runCatching { DocumentsContract.deleteDocument(contentResolver, destino) }
            throw erro
        }
    }

    private fun exportar(destino: Uri) {
        val temporario = File.createTempFile("relatos-", ".tmp", cacheDir)
        try {
            ZipOutputStream(temporario.outputStream().buffered()).use { saida ->
                for (relato in arquivos()) {
                    ZipFile(relato).use { origem ->
                        for (entrada in origem.entries()) {
                            saida.putNextEntry(ZipEntry(entrada.name))
                            origem.getInputStream(entrada).use { it.copyTo(saida) }
                            saida.closeEntry()
                        }
                    }
                }
            }
            copiarParaNovoDocumento(destino, temporario)
        } finally {
            temporario.delete()
        }
    }
}

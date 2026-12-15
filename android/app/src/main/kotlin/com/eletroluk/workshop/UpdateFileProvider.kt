package com.eletroluk.workshop

import androidx.core.content.FileProvider

/** Classe própria para não colidir, na fusão dos manifests, com o FileProvider dos plugins. */
class UpdateFileProvider : FileProvider()

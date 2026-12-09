import { requireNativeModule } from 'expo';

export type ModelType = 'cong' | 'cong-global' | 'knlm' | 'sbg';

export interface KiwiOptions {
  modelType?: ModelType;
  /** A local directory containing extracted Kiwi model files, as a file URI or absolute path. */
  modelPath?: string;
}

export interface Token {
  form: string;
  tag: string;
  /** Zero-based UTF-16 position in the input. */
  start: number;
  /** Length in UTF-16 code units. */
  len: number;
  /** Exclusive UTF-16 end position. */
  end: number;
  /** Dictionary morpheme behind an allomorph, when available. */
  base_form: string;
  lemma: string;
}

interface NativeKiwi {
  prepare(model: ModelType, path: string | null): Promise<void>;
  tokenize(text: string, model: ModelType, path: string | null): Promise<Token[]>;
  unload(model: ModelType, path: string | null): Promise<void>;
}

export class Kiwi {
  private readonly model: ModelType;
  private readonly path: string | null;

  constructor({ modelType = 'cong', modelPath }: KiwiOptions = {}) {
    this.model = modelType;
    this.path = modelPath ?? null;
  }

  /** Optionally load the selected model before the first tokenize call. */
  async prepare(): Promise<void> {
    await requireNativeModule<NativeKiwi>('KiwiExpo').prepare(this.model, this.path);
  }

  async tokenize(text: string): Promise<Token[]> {
    return requireNativeModule<NativeKiwi>('KiwiExpo').tokenize(text, this.model, this.path);
  }

  /** Release this model if it is currently loaded. Future calls can reload it. */
  async unload(): Promise<void> {
    await requireNativeModule<NativeKiwi>('KiwiExpo').unload(this.model, this.path);
  }
}

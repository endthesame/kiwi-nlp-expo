import { requireNativeModule } from 'expo';

const upstream: { tag: string; modelArchive: string; modelSha256: string } =
  require('../kiwi-upstream.json');
const pkg: { version: string; repository: { url: string } } = require('../package.json');
const repository = pkg.repository.url.replace(/\.git$/, '');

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

export type Analysis = [tokens: Token[], score: number];

export interface Sentence {
  text: string;
  /** Inclusive start and exclusive end in UTF-16 code units. */
  start: number;
  end: number;
}

interface NativeKiwi {
  readonly engineVersion: string;
  analyze(
    text: string, topN: number, model: ModelType, path: string | null
  ): Promise<{ tokens: Token[]; score: number }[]>;
  splitIntoSents(text: string, model: ModelType, path: string | null): Promise<Sentence[]>;
  prepare(model: ModelType, path: string | null): Promise<void>;
  tokenize(text: string, model: ModelType, path: string | null): Promise<Token[]>;
  unload(model: ModelType, path: string | null): Promise<void>;
}

export class Kiwi {
  /** Version of the native Kiwi library linked into the installed app. */
  static get engineVersion(): string {
    return requireNativeModule<NativeKiwi>('KiwiExpo').engineVersion;
  }

  /** Official ConG download for this package, independent of the active model. */
  static readonly recommendedModel = Object.freeze({
    modelType: 'cong',
    version: upstream.tag.slice(1),
    archive: upstream.modelArchive,
    sha256: upstream.modelSha256,
    url: `${repository}/releases/download/v${pkg.version}/${upstream.modelArchive}`,
  });

  private readonly model: ModelType;
  private readonly path: string | null;

  constructor({ modelType = 'cong', modelPath }: KiwiOptions = {}) {
    this.model = modelType;
    this.path = modelPath ?? null;
  }

  /** Optionally load the selected model before the first analysis. */
  async prepare(): Promise<void> {
    await requireNativeModule<NativeKiwi>('KiwiExpo').prepare(this.model, this.path);
  }

  async tokenize(text: string): Promise<Token[]> {
    return requireNativeModule<NativeKiwi>('KiwiExpo').tokenize(text, this.model, this.path);
  }

  /** Return up to topN analyses in descending score order. */
  async analyze(text: string, topN = 1): Promise<Analysis[]> {
    if (!Number.isInteger(topN) || topN < 1 || topN > 100) {
      throw new RangeError('topN must be an integer between 1 and 100');
    }
    const results = await requireNativeModule<NativeKiwi>('KiwiExpo').analyze(
      text, topN, this.model, this.path
    );
    return results.map(({ tokens, score }) => [tokens, score]);
  }

  async splitIntoSents(text: string): Promise<Sentence[]> {
    return requireNativeModule<NativeKiwi>('KiwiExpo').splitIntoSents(text, this.model, this.path);
  }

  /** Release this model if it is currently loaded. Future calls can reload it. */
  async unload(): Promise<void> {
    await requireNativeModule<NativeKiwi>('KiwiExpo').unload(this.model, this.path);
  }
}

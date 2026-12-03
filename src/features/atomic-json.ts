/** 整形済み JSON を fsync 付きで書き、親ディレクトリも作る `writeJsonAtomic` のオプション。 */
export const JSON_STORE_WRITE_OPTIONS = {
  indent: 2,
  trailingNewline: true,
  fsync: true,
  mkdir: true,
} as const

/** 渡された処理を 1 つずつ順番に実行する。先の処理が失敗しても後続は実行される。 */
export class SerialQueue {
  private queue: Promise<unknown> = Promise.resolve()

  enqueue<T>(task: () => Promise<T>): Promise<T> {
    const result = this.queue.then(task)
    this.queue = result.then(() => undefined).catch(() => undefined)
    return result
  }
}

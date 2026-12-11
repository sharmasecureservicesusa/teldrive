import type { ReactNode } from "react";
import type { FileEntry } from "@/api/types";
import { AppDialog } from "@/components/dialogs/app-dialog";
import { useDateTimeFormatter, useFormatBytes } from "@/lib/format";
import { useAppLocale } from "@/lib/locale";

export function FileInfoDialog({
  file,
  onOpenChange,
}: {
  file?: FileEntry;
  onOpenChange: (open: boolean) => void;
}) {
  const { t } = useAppLocale();
  const formatBytes = useFormatBytes();
  const formatDateTime = useDateTimeFormatter();
  if (!file) return null;

  const size =
    file.kind === "folder"
      ? file.size != null
        ? formatBytes(file.size)
        : t("browser.folderKind")
      : formatBytes(file.size ?? 0);

  return (
    <AppDialog
      open
      onOpenChange={onOpenChange}
      title={t("info.title")}
      description={file.name}
      size="md"
    >
      <dl className="grid grid-cols-[max-content_minmax(0,1fr)] gap-x-6 gap-y-3 text-sm">
        <InfoRow label={t("files.nameLabel")}>{file.name}</InfoRow>
        <InfoRow label={t("info.kind")}>
          {file.kind === "folder" ? t("browser.folderKind") : t("info.kindFile")}
        </InfoRow>
        <InfoRow label={t("info.size")}>{size}</InfoRow>
        <InfoRow label={t("info.modified")}>
          <time dateTime={file.modTime}>{formatDateTime.format(new Date(file.modTime))}</time>
        </InfoRow>
        {file.mimeType ? <InfoRow label={t("info.type")}>{file.mimeType}</InfoRow> : null}
        <InfoRow label={t("info.encrypted")}>
          {file.encryption ? t("info.yes") : t("info.no")}
        </InfoRow>
      </dl>
    </AppDialog>
  );
}

function InfoRow({ label, children }: { label: string; children: ReactNode }) {
  return (
    <>
      <dt className="text-muted">{label}</dt>
      <dd className="min-w-0 font-medium break-all text-foreground">{children}</dd>
    </>
  );
}

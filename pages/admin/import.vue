<template>
  <v-container>
    <v-overlay v-model="loading" absolute class="d-flex align-center justify-center">
      <v-progress-circular indeterminate size="64" color="primary" />
    </v-overlay>
    <v-card variant="tonal" class="pa-6">
      <v-card-title class="d-flex flex-column align-start w-100">
        <v-btn
          color="primary"
          prepend-icon="mdi-home"
          class="mb-2 w-100 w-sm-auto"
          small
          @click="$router.push('/home')"
        >
          Home
        </v-btn>
        <div class="d-flex align-center">
          <span class="text-h5">Import Spreadsheet Data</span>
        </div>
        <div class="d-flex align-center">
          <v-icon icon="mdi-flag" color="red-darken-3" size="32" class="mr-2" />
          <span class="text-subtitle-1 font-weight-bold" style="color: #b71c1c">
            <em>STOP!! Unless you know what you are doing!</em>
          </span>
        </div>
        <OVTypeSelector v-model="ovType" />
      </v-card-title>
      <v-card class="pa-6 mb-4">
        <v-row>
          <v-col>
            <v-text-field v-model="year" label="Masonic year" prepend-inner-icon="mdi-calendar" />
          </v-col>
        </v-row>
        <v-row>
          <v-col>
            <v-file-input
              label="Official Visit spreadsheet"
              accept=".xlsx,.xls"
              prepend-icon="mdi-file-excel"
              variant="outlined"
              @change="handleFile"
            />
          </v-col>
        </v-row>
      </v-card>

      <v-card class="pa-6 mb-4">
        <span class="text-h6">Import Active Officers</span>
        <v-row>
          <v-col>
            <v-text-field v-model="aoSheetName" label="Sheet name" />
          </v-col>
        </v-row>
        <v-row>
          <v-col>
            <v-btn color="primary" @click="importActiveOfficers">Import</v-btn>
          </v-col>
        </v-row>
      </v-card>
      <v-card class="pa-6">
        <span class="text-h6">Import VIPs</span>
        <v-row>
          <v-col>
            <v-text-field v-model="vipSheetName" label="Sheet name" />
          </v-col>
        </v-row>
        <v-row> </v-row>
        <v-row>
          <v-col>
            <v-btn color="primary" @click="importVIPs">Import</v-btn>
          </v-col>
        </v-row>
      </v-card>

      <v-card v-if="ovType === 'ra' && masonicYear !== '25-26'" class="pa-6 mb-4">
        <span class="text-h6">Import Contact Details</span>
        <v-row>
          <v-col>
            <v-text-field v-model="raCdSheetName" label="Sheet name" />
          </v-col>
        </v-row>
        <v-row>
          <v-col>
            <v-btn color="primary" @click="importContactDetails">Import</v-btn>
          </v-col>
        </v-row>
      </v-card>

      <v-card class="pa-6">
        <span class="text-h6">Import Official Visits</span>
        <v-row>
          <v-col>
            <v-text-field v-model="ovSheetName" label="Sheet name" />
          </v-col>
        </v-row>
        <v-row> </v-row>
        <v-row>
          <v-col>
            <v-btn color="primary" @click="importOfficialVisits">Import</v-btn>
          </v-col>
        </v-row>
      </v-card>
    </v-card>
    <v-dialog v-model="importErrorsExist" max-width="400">
      <v-card>
        <v-card-title>Import errors</v-card-title>
        <v-card-text v-for="(e, i) of importErrorsFound" :key="i"> * {{ e }} </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn color="primary" @click="importErrorsExist = false">OK</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </v-container>
</template>

<script setup lang="ts">
import * as XLSX from 'xlsx';
import type { EnrichedCell } from '~/types';

const logger = useLogger('import');

const makeToast = useToast();
const loading = ref(false);
const { masonicYear, paddedMasonicYear, fullMasonicYear } = useMasonicYear();
const year = ref(masonicYear);
const file = ref<File | null>(null);
const importErrorsExist = ref(false);
const importErrorsFound = ref<string[]>([]);
const { ovType, saveOvType } = useOvType();

const handleFile = (event: Event) => {
  const target = event.target as HTMLInputElement;
  if (target.files?.[0]) {
    file.value = target.files[0];
  }
};

const raAoSheetName = computed(() => {
  if (masonicYear === '2526') return `Matrix 20${year.value}`;
  return `${fullMasonicYear} Official Visits`;
});

const raVipSheetName = computed(() => {
  if (masonicYear === '2526') return `Matrix 20${year.value}`;
  return `${fullMasonicYear} Official Visits`;
});

const raOvSheetName = computed(() => {
  if (masonicYear === '2526') return `Matrix 20${year.value}`;
  return `${fullMasonicYear} Official Visits`;
});

const aoSheetName = computed(() =>
  ovType.value === 'craft' ? 'Active Officers' : raAoSheetName.value
);

const vipSheetName = computed(() =>
  ovType.value === 'craft' ? 'VIPs Contact Details' : raVipSheetName.value
);

const ovSheetName = computed(() =>
  ovType.value === 'craft' ? `${paddedMasonicYear(year.value)} Visits` : raOvSheetName.value
);

const raCdSheetName = computed(() => 'Contact Details');

const handleErrors = (sheet: string, success: boolean, imported: number) => {
  if (success) {
    makeToast(
      `${imported} items imported from sheet ${sheet} for year ${year.value} successfully but some errors occurred`,
      success ? 'warning' : 'error'
    );
    return;
  }
  makeToast(`Errors occurred importing sheet ${sheet} for year ${year.value}`, 'error');
};

const importActiveOfficers = async () => {
  if (!file.value) return alert('Select a file first.');
  loading.value = true;
  try {
    const data = await readExcel(file.value, aoSheetName.value);
    const { success, imported, importErrors } = await useActiveOfficerApi().import(
      ovType.value,
      data as Record<string, unknown>[],
      year.value
    );
    if (importErrors.length) {
      importErrorsFound.value = importErrors;
      importErrorsExist.value = true;
      handleErrors(aoSheetName.value, success, imported);
    } else {
      makeToast(
        `Active Officers on sheet ${aoSheetName.value} imported successfully for year ${year.value}`
      );
    }
  } catch (err) {
    makeToast((err as Error).message, 'error');
  } finally {
    loading.value = false;
  }
};

const importContactDetails = async () => {
  if (!file.value) return alert('Select a file first.');
  loading.value = true;
  try {
    const data = await readExcel(file.value, raCdSheetName.value);
    const { success, imported, importErrors } = await useContactDetailsApi().import(
      ovType.value,
      data as Record<string, unknown>[],
      year.value
    );
    if (importErrors.length) {
      importErrorsFound.value = importErrors;
      importErrorsExist.value = true;
      handleErrors(raCdSheetName.value, success, imported);
    } else {
      makeToast(
        `Active Officers on sheet ${raCdSheetName.value} imported successfully for year ${year.value}`
      );
    }
  } catch (err) {
    makeToast((err as Error).message, 'error');
  } finally {
    loading.value = false;
  }
};

const importOfficialVisits = async () => {
  if (!file.value) return alert('Select a file first.');
  loading.value = true;
  try {
    const data = await readExcel(file.value, ovSheetName.value, ovType.value === 'ra');
    const { success, imported, importErrors } = await useOVMasterApi().import(
      ovType.value,
      data as EnrichedCell[][],
      year.value
    );
    if (importErrors.length) {
      importErrorsFound.value = importErrors;
      importErrorsExist.value = true;
      handleErrors(ovSheetName.value, success, imported);
    } else {
      makeToast(`OVs from sheet ${ovSheetName.value} imported successfully for year ${year.value}`);
    }
  } catch (err) {
    makeToast((err as Error).message, 'error');
    logger.error((err as Error).message);
  } finally {
    loading.value = false;
  }
};

const importVIPs = async () => {
  if (!file.value) return alert('Select a file first.');
  loading.value = true;
  try {
    const data = (await readExcel(file.value, vipSheetName.value)) as Record<string, unknown>[];
    // Tidy up this data first
    const tidy =
      ovType.value === 'ra'
        ? data
        : data
            .map((r) => {
              const columns = Object.keys(r);
              const officeKey = columns.find(
                (c) => c.indexOf('Province of Hampshire and Isle of Wight') >= 0
              ) as string;
              const clean = {
                Office: (r[officeKey] as string).toUpperCase(),
                Name: r.__EMPTY,
                Address: r.__EMPTY_1,
                Email: r.__EMPTY_2,
                Phone: r.__EMPTY_3,
                Mobile: r.__EMPTY_4,
              };
              return clean;
            })
            .filter((r) => r.Name !== 'Name');
    const { success, imported, importErrors } = await useVIPApi().import(
      ovType.value,
      tidy,
      year.value
    );
    if (importErrors.length) {
      importErrorsFound.value = importErrors;
      importErrorsExist.value = true;
      handleErrors(vipSheetName.value, success, imported);
    } else {
      makeToast(
        `VIPs from sheet ${vipSheetName.value} imported successfully for year ${year.value}`
      );
    }
  } catch (err) {
    makeToast((err as Error).message, 'error');
    logger.error((err as Error).message);
  } finally {
    loading.value = false;
  }
};

async function readExcel(file: File, sheetName: string, cellStyles?: boolean) {
  const arrayBuffer = await file.arrayBuffer();
  const workbook = XLSX.read(arrayBuffer, { type: 'array', cellStyles });
  const sheet = workbook.Sheets[sheetName];
  if (!sheet) throw new Error(`Sheet "${sheetName}" not found`);

  // RA officer/VIP imports use the first row as generated JSON keys.
  // Stray cells in row 1 (e.g. B1/Y1) shift SheetJS __EMPTY keys,
  // making the rank column appear numeric and corrupting the mapping.
  // The RA matrix has its intended first-row anchor at H1.
  if (ovType.value === 'ra' && sheetName === raOvSheetName.value && !cellStyles) {
    for (const address of Object.keys(sheet)) {
      if (/^[A-Z]+1$/.test(address) && address !== 'H1') {
        delete sheet[address];
      }
    }
  }

  return cellStyles
    ? sheetToEnrichedJson(sheet)
    : (XLSX.utils.sheet_to_json(sheet) as Record<string, unknown>[]);
}

function isColumnHidden(sheet: XLSX.WorkSheet, colIndex: number) {
  return sheet['!cols']?.[colIndex]?.hidden === true;
}

function sheetToEnrichedJson(sheet: XLSX.WorkSheet): EnrichedCell[][] {
  const start = XLSX.utils.decode_cell('A1');
  const end = XLSX.utils.decode_cell('BX100');

  const rows: EnrichedCell[][] = [];

  for (let r = start.r; r <= end.r; r++) {
    const row: EnrichedCell[] = [];

    for (let c = start.c; c <= end.c; c++) {
      if (isColumnHidden(sheet, c)) {
        logger.debug(`Col ${c} is hidden`);
        continue;
      }
      const address = XLSX.utils.encode_cell({ r, c });
      const cell = sheet[address];

      row.push({
        address,
        row: r,
        col: c,
        value: cell?.v ?? null,
        colour: cell?.s?.bgColor?.rgb
          ? cell?.s?.bgColor?.rgb
          : cell?.s?.fgColor?.rgb
            ? cell?.s?.fgColor?.rgb
            : null,
      });
    }

    rows.push(row);
  }
  return rows;
}

watch(ovType, async () => {
  saveOvType(ovType.value);
});
</script>

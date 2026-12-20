#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define GPT_BUF_SIZE 0x4400
#define GPT_HDR_OFF  0x200
#define GPT_ENT_OFF  0x400
#define GPT_ENT_NUM  128
#define GPT_ENT_SIZE 128

static const uint8_t BIOS_GRUB_GUID[16] = "Hah!IdontNeedEFI";
static const uint8_t ZERO_GUID[16] = {0};

int main(int argc, char **argv) {
    int ret = 0;
    int fd;
    uint8_t *buf;
    uint64_t min_lba = 0;

    if (argc != 2) {
        puts("usage: vtoycheck /dev/sdb");
        return 1;
    }

    fd = open(argv[1], O_RDONLY);
    if (fd < 0) {
        printf("Failed to open %s\n", argv[1]);
        return 2;
    }

    buf = malloc(GPT_BUF_SIZE);
    if (!buf) {
        puts("Failed to malloc");
        close(fd);
        return 3;
    }

    size_t got = 0;
    while (got < GPT_BUF_SIZE) {
        ssize_t n = read(fd, buf + got, GPT_BUF_SIZE - got);
        if (n <= 0)
            break;
        got += (size_t)n;
    }

    if (got < GPT_BUF_SIZE || memcmp(buf + GPT_HDR_OFF, "EFI PART", 8) != 0) {
        puts("NOT gpt partition");
        ret = 4;
        goto out;
    }

    uint8_t *ent = buf + GPT_ENT_OFF;
    for (int i = 0; i < GPT_ENT_NUM; i++) {
        if (memcmp(ent + i * GPT_ENT_SIZE, BIOS_GRUB_GUID, 16) == 0) {
            puts("biosgrub partition exist");
            ret = 5;
            goto out;
        }
    }

    for (int i = 0; i < GPT_ENT_NUM; i++) {
        uint8_t *e = ent + i * GPT_ENT_SIZE;
        if (memcmp(e, ZERO_GUID, 16) == 0 && memcmp(e + 16, ZERO_GUID, 16) == 0)
            continue;

        uint64_t first_lba = 0;
        memcpy(&first_lba, e + 0x20, sizeof(first_lba));
        if (min_lba == 0 || first_lba < min_lba)
            min_lba = first_lba;
    }

    if (min_lba == 0) {
        puts("No partitions found in GPT");
        ret = 6;
    } else if (min_lba <= 0x7ff) {
        printf("Partition gap too small %llu\n", (unsigned long long)min_lba);
        ret = 6;
    }

out:
    free(buf);
    close(fd);
    return ret;
}

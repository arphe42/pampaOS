image_name := "localhost/pampaos-desktop"
dev_image_name := "localhost/pampaos-dev"

# Compiler base puis desktop localement
build:
    sudo podman build -t localhost/pampaos-base -f base/Containerfile .
    sudo podman build --build-arg BASE_IMAGE=localhost/pampaos-base -t {{image_name}} -f desktop/Containerfile .

# Compiler la variante dev à partir de desktop
build-dev: build
    sudo podman build -t {{dev_image_name}} -f dev/Containerfile .

# Générer un disque qcow2 bootable pour QEMU/KVM
qcow2: build
    mkdir -p output
    sudo podman run --rm -it --privileged \
        --security-opt label=type:unconfined_t \
        -v $(pwd)/output:/output \
        -v /var/lib/containers/storage:/var/lib/containers/storage \
        quay.io/centos-bootc/bootc-image-builder:latest \
        --type qcow2 \
        --config /config.toml \
        {{image_name}}
